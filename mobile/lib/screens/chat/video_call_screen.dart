import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../safety/report_profile_screen.dart';

class VideoCallScreen extends StatefulWidget {
  final AppState appState;
  final String matchId;
  final Date2User otherUser;
  final bool isCaller;
  final String? incomingCallId;

  const VideoCallScreen({
    super.key,
    required this.appState,
    required this.matchId,
    required this.otherUser,
    required this.isCaller,
    this.incomingCallId,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  late final String _callId;
  String _status = 'ringing'; // ringing | active | declined | expired
  bool _muted = false;
  bool _cameraOff = false;
  bool _speakerOn = true;
  int _seconds = 0;
  Timer? _timer;
  Timer? _ringTimeoutTimer;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  final _localRenderer = RTCVideoRenderer();
  final _remoteRenderer = RTCVideoRenderer();
  bool _renderersReady = false;
  RTCPeerConnection? _pc;
  MediaStream? _localStream;

  @override
  void initState() {
    super.initState();
    _callId = widget.incomingCallId ?? 'call-${DateTime.now().millisecondsSinceEpoch}';
    _initRenderers();

    if (widget.isCaller) {
      widget.appState.sendWs({
        'type': 'call:request',
        'callId': _callId,
        'matchId': widget.matchId,
        'targetUserId': widget.otherUser.id,
        'payload': {
          'callerName': widget.appState.currentUser?.firstName ?? 'Your match',
          'callerPhoto': widget.appState.currentUser?.primaryPhoto ?? '',
        },
      });
    }

    // 45-second mutual-consent ring timeout
    _ringTimeoutTimer = Timer(const Duration(seconds: 45), () {
      if (mounted && _status == 'ringing') {
        setState(() => _status = 'expired');
        widget.appState.sendWs({
          'type': 'call:end',
          'callId': _callId,
          'matchId': widget.matchId,
        });
      }
    });

    _wsSub = widget.appState.wsEvents.listen((event) async {
      if (event['callId'] != _callId) return;
      final type = event['type'] as String?;
      if (type == 'call:accepted') {
        _ringTimeoutTimer?.cancel();
        _startTimer();
        await _startWebRtc(createOffer: widget.isCaller);
      } else if (type == 'call:signal') {
        await _handleSignal(event['payload'] as Map<String, dynamic>? ?? const {});
      } else if (type == 'call:declined') {
        _ringTimeoutTimer?.cancel();
        if (mounted) setState(() => _status = 'declined');
      } else if (type == 'call:ended') {
        _ringTimeoutTimer?.cancel();
        if (mounted) Navigator.pop(context);
      }
    });
  }

  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    if (mounted) setState(() => _renderersReady = true);
  }

  // Media starts ONLY after mutual consent (call:accept / call:accepted)
  Future<void> _startWebRtc({required bool createOffer}) async {
    try {
      final config = <String, dynamic>{
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
        ],
      };
      _pc = await createPeerConnection(config);

      _pc!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate != null) {
          widget.appState.sendWs({
            'type': 'call:signal',
            'callId': _callId,
            'targetUserId': widget.otherUser.id,
            'payload': {
              'kind': 'ice',
              'candidate': candidate.candidate,
              'sdpMid': candidate.sdpMid,
              'sdpMLineIndex': candidate.sdpMLineIndex,
            },
          });
        }
      };

      _pc!.onTrack = (RTCTrackEvent event) {
        if (event.streams.isNotEmpty && mounted) {
          setState(() {
            _remoteRenderer.srcObject = event.streams.first;
          });
        }
      };

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {'facingMode': 'user'},
      });
      if (mounted) {
        setState(() {
          _localRenderer.srcObject = _localStream;
        });
      }
      for (final track in _localStream!.getTracks()) {
        await _pc!.addTrack(track, _localStream!);
      }

      if (createOffer) {
        final offer = await _pc!.createOffer();
        await _pc!.setLocalDescription(offer);
        widget.appState.sendWs({
          'type': 'call:signal',
          'callId': _callId,
          'targetUserId': widget.otherUser.id,
          'payload': {
            'kind': 'sdp',
            'type': offer.type,
            'sdp': offer.sdp,
          },
        });
      }
    } catch (_) {
      // Emulator or device without camera/mic hardware still preserves call UI & signaling
    }
  }

  Future<void> _handleSignal(Map<String, dynamic> payload) async {
    if (_pc == null) {
      await _startWebRtc(createOffer: false);
    }
    if (_pc == null) return;

    final kind = payload['kind'] as String?;
    if (kind == 'sdp') {
      final sdp = payload['sdp'] as String?;
      final type = payload['type'] as String?;
      if (sdp != null && type != null) {
        await _pc!.setRemoteDescription(RTCSessionDescription(sdp, type));
        if (type == 'offer') {
          final answer = await _pc!.createAnswer();
          await _pc!.setLocalDescription(answer);
          widget.appState.sendWs({
            'type': 'call:signal',
            'callId': _callId,
            'targetUserId': widget.otherUser.id,
            'payload': {
              'kind': 'sdp',
              'type': answer.type,
              'sdp': answer.sdp,
            },
          });
        }
      }
    } else if (kind == 'ice') {
      final cand = payload['candidate'] as String?;
      if (cand != null) {
        await _pc!.addCandidate(
          RTCIceCandidate(
            cand,
            payload['sdpMid'] as String?,
            payload['sdpMLineIndex'] as int?,
          ),
        );
      }
    }
  }

  void _startTimer() {
    setState(() => _status = 'active');
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  Future<void> _accept() async {
    _ringTimeoutTimer?.cancel();
    widget.appState.sendWs({
      'type': 'call:accept',
      'callId': _callId,
      'matchId': widget.matchId,
    });
    _startTimer();
    await _startWebRtc(createOffer: false);
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    for (final t in _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !_muted;
    }
  }

  void _toggleCamera() {
    setState(() => _cameraOff = !_cameraOff);
    for (final t in _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !_cameraOff;
    }
  }

  Future<void> _flipCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[];
    if (tracks.isNotEmpty) {
      await Helper.switchCamera(tracks.first);
    }
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _speakerOn = !_speakerOn);
    await Helper.setSpeakerphoneOn(_speakerOn);
  }

  void _endCall() {
    _ringTimeoutTimer?.cancel();
    widget.appState.sendWs({
      'type': _status == 'ringing' && !widget.isCaller ? 'call:decline' : 'call:end',
      'callId': _callId,
      'matchId': widget.matchId,
    });
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ringTimeoutTimer?.cancel();
    _wsSub?.cancel();
    _localStream?.dispose();
    _pc?.close();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  String get _formattedTimer {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.appState.currentUser;
    final hasRemoteVideo = _renderersReady && _remoteRenderer.srcObject != null;
    final hasLocalVideo = _renderersReady && _localRenderer.srcObject != null && !_cameraOff;

    return Scaffold(
      backgroundColor: Date2Colors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24, vertical: Date2Spacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Date2IconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: _endCall,
                  ),
                  Row(
                    children: [
                      Date2IconButton(
                        icon: _speakerOn ? Icons.volume_up_outlined : Icons.hearing_outlined,
                        onTap: _toggleSpeaker,
                      ),
                      const SizedBox(width: 8),
                      Date2IconButton(
                        icon: Icons.flag_outlined,
                        iconColor: Date2Colors.danger,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ReportProfileScreen(
                              appState: widget.appState,
                              targetUser: widget.otherUser,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: Date2Spacing.s12),
              Text('LIVE CALL', style: Date2Type.eyebrow()),
              const SizedBox(height: 2),
              Text('Video chat', style: Date2Type.title()),
              const SizedBox(height: Date2Spacing.s16),

              // Framed rounded video card matching PDF
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Date2Colors.surface,
                    borderRadius: BorderRadius.circular(Date2Radius.r24),
                    border: Border.all(color: Date2Colors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasRemoteVideo)
                        RTCVideoView(_remoteRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                      else
                        Date2NetworkImage(
                          url: widget.otherUser.primaryPhoto,
                          baseUrl: widget.appState.api.baseUrl,
                        ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Date2Colors.ink.withValues(alpha: 0.65),
                              ],
                              stops: const [0.55, 1.0],
                            ),
                          ),
                        ),
                      ),
                      // Top-left timer pill in #E3FF85
                      Positioned(
                        top: 14,
                        left: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Date2Colors.action,
                            borderRadius: BorderRadius.circular(Date2Radius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Date2Colors.ink,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _status == 'active'
                                    ? _formattedTimer
                                    : _status == 'declined'
                                        ? 'Declined'
                                        : _status == 'expired'
                                            ? 'No answer'
                                            : 'Waiting…',
                                style: Date2Type.eyebrow(Date2Colors.ink),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Top-right local PiP preview
                      Positioned(
                        top: 14,
                        right: 14,
                        child: Container(
                          width: 84,
                          height: 112,
                          decoration: BoxDecoration(
                            color: Date2Colors.surface,
                            borderRadius: BorderRadius.circular(Date2Radius.r16),
                            border: Border.all(color: Date2Colors.canvas, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Date2Colors.ink.withValues(alpha: 0.2),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (hasLocalVideo)
                                RTCVideoView(
                                  _localRenderer,
                                  mirror: true,
                                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                                )
                              else if (!_cameraOff && me != null && me.primaryPhoto.isNotEmpty)
                                Date2NetworkImage(
                                  url: me.primaryPhoto,
                                  baseUrl: widget.appState.api.baseUrl,
                                )
                              else
                                const Center(
                                  child: Icon(Icons.videocam_off_rounded, color: Date2Colors.ink),
                                ),
                              Positioned(
                                bottom: 6,
                                left: 8,
                                child: Text(
                                  'You',
                                  style: Date2Type.eyebrow(Date2Colors.canvas),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Bottom-left remote name
                      Positioned(
                        left: 18,
                        bottom: 18,
                        child: Text(
                          widget.otherUser.firstName,
                          style: Date2Type.title(Date2Colors.canvas),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Date2Spacing.s24),

              if (_status == 'declined' || _status == 'expired')
                Date2Button(
                  label: 'Close',
                  variant: Date2ButtonVariant.secondary,
                  onPressed: () => Navigator.pop(context),
                )
              else if (_status == 'ringing' && !widget.isCaller)
                Row(
                  children: [
                    Expanded(
                      child: Date2Button(
                        label: 'Decline',
                        variant: Date2ButtonVariant.destructive,
                        onPressed: _endCall,
                      ),
                    ),
                    const SizedBox(width: Date2Spacing.s12),
                    Expanded(
                      child: Date2Button(
                        label: 'Accept call',
                        onPressed: _accept,
                      ),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _CallControl(
                      icon: _muted ? Icons.mic_off_rounded : Icons.mic_none_rounded,
                      label: 'Mute',
                      active: _muted,
                      onTap: _toggleMute,
                    ),
                    _CallControl(
                      icon: _cameraOff ? Icons.videocam_off_rounded : Icons.videocam_outlined,
                      label: 'Camera',
                      active: _cameraOff,
                      onTap: _toggleCamera,
                    ),
                    _CallControl(
                      icon: Icons.flip_camera_ios_outlined,
                      label: 'Flip',
                      onTap: _flipCamera,
                    ),
                    _CallControl(
                      icon: Icons.call_end_rounded,
                      label: 'End call',
                      isDanger: true,
                      onTap: _endCall,
                    ),
                  ],
                ),
              const SizedBox(height: Date2Spacing.s8),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallControl extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool isDanger;
  final VoidCallback onTap;

  const _CallControl({
    required this.icon,
    required this.label,
    this.active = false,
    this.isDanger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDanger
        ? Date2Colors.danger
        : active
            ? Date2Colors.action
            : Date2Colors.surface;
    final fg = isDanger ? Date2Colors.canvas : Date2Colors.ink;

    return Column(
      children: [
        Material(
          color: bg,
          shape: CircleBorder(
            side: isDanger ? BorderSide.none : const BorderSide(color: Date2Colors.border),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 54,
              height: 54,
              child: Icon(icon, color: fg),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: Date2Type.small(Date2Colors.ink)),
      ],
    );
  }
}
