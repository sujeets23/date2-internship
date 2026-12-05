import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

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
  String _status = 'ringing'; // ringing | active | ended
  bool _muted = false;
  bool _cameraOff = false;
  int _seconds = 0;
  Timer? _timer;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  @override
  void initState() {
    super.initState();
    _callId = widget.incomingCallId ?? 'call-${DateTime.now().millisecondsSinceEpoch}';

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
    } else {
      _status = 'ringing';
    }

    _wsSub = widget.appState.wsEvents.listen((event) {
      if (event['callId'] != _callId) return;
      final type = event['type'] as String?;
      if (type == 'call:accepted') {
        _startTimer();
      } else if (type == 'call:declined' || type == 'call:ended') {
        if (mounted) Navigator.pop(context);
      }
    });
  }

  void _startTimer() {
    setState(() => _status = 'active');
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  void _accept() {
    widget.appState.sendWs({
      'type': 'call:accept',
      'callId': _callId,
      'matchId': widget.matchId,
    });
    _startTimer();
  }

  void _endCall() {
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
    _wsSub?.cancel();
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
                  Date2IconButton(
                    icon: Icons.more_horiz_rounded,
                    onTap: () {},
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
                                _status == 'active' ? _formattedTimer : 'Waiting…',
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
                              if (!_cameraOff && me != null && me.primaryPhoto.isNotEmpty)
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

              if (_status == 'ringing' && !widget.isCaller)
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
                      onTap: () => setState(() => _muted = !_muted),
                    ),
                    _CallControl(
                      icon: _cameraOff ? Icons.videocam_off_rounded : Icons.videocam_outlined,
                      label: 'Camera',
                      active: _cameraOff,
                      onTap: () => setState(() => _cameraOff = !_cameraOff),
                    ),
                    _CallControl(
                      icon: Icons.flip_camera_ios_outlined,
                      label: 'Flip',
                      onTap: () {},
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
