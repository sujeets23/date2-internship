import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../safety/report_profile_screen.dart';
import 'ai_date_planner_sheet.dart';
import 'icebreaker_games_screen.dart';
import 'video_call_screen.dart';

class ChatThreadScreen extends StatefulWidget {
  final AppState appState;
  final String matchId;
  final Date2User otherUser;

  const ChatThreadScreen({
    super.key,
    required this.appState,
    required this.matchId,
    required this.otherUser,
  });

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();

  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _vanishMode = false;
  bool _otherTyping = false;
  bool _loadingWingman = false;
  List<String> _wingmanSuggestions = [];
  String? _wingmanNotice;

  // Voice recording state
  bool _isRecording = false;
  bool _uploadingVoice = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  String? _playingMsgId;

  StreamSubscription<Map<String, dynamic>>? _wsSub;
  StreamSubscription<void>? _playerCompleteSub;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _playerCompleteSub = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingMsgId = null);
    });
    _wsSub = widget.appState.wsEvents.listen((event) {
      if (event['matchId'] != widget.matchId) return;
      final type = event['type'] as String?;
      if (type == 'message:new') {
        final msg = ChatMessage.fromJson(event['message'] as Map<String, dynamic>);
        if (mounted) {
          setState(() => _messages.add(msg));
          _scrollToBottom();
        }
      } else if (type == 'typing') {
        if (mounted) setState(() => _otherTyping = event['isTyping'] == true);
      } else if (type == 'vanish:toggled') {
        if (mounted) setState(() => _vanishMode = event['enabled'] == true);
      } else if (type == 'message:vanish_cleared') {
        if (mounted) {
          setState(() => _messages.removeWhere((m) => m.isVanish));
        }
      }
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _playerCompleteSub?.cancel();
    _wsSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (widget.matchId.startsWith('preview-')) {
      if (!mounted) return;
      setState(() {
        _messages = [
          ChatMessage(
            id: 'pm1',
            matchId: widget.matchId,
            senderId: widget.otherUser.id,
            content: 'Okay, important question: what’s your ideal slow Sunday?',
            createdAt: '2026-12-04 09:23:00',
          ),
          ChatMessage(
            id: 'pm2',
            matchId: widget.matchId,
            senderId: widget.appState.currentUser?.id ?? 'preview-user',
            content: 'Coffee, a long walk, and a movie without checking my phone once.',
            createdAt: '2026-12-04 09:26:00',
          ),
          ChatMessage(
            id: 'pm3',
            matchId: widget.matchId,
            senderId: widget.otherUser.id,
            content: 'That little cinema on the corner?',
            createdAt: '2026-12-04 09:38:00',
          ),
          ChatMessage(
            id: 'pm4',
            matchId: widget.matchId,
            senderId: widget.otherUser.id,
            content: 'Exactly. Want to go Saturday?',
            createdAt: '2026-12-04 09:40:00',
          ),
        ];
        _loading = false;
      });
      _scrollToBottom();
      return;
    }
    try {
      final res = await widget.appState.api.get('/api/chats/${widget.matchId}/messages');
      if (!mounted) return;
      setState(() {
        _vanishMode = res['vanishMode'] == true;
        _messages = (res['messages'] as List)
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList();
        _loading = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? overrideText]) async {
    final text = (overrideText ?? _msgCtrl.text).trim();
    if (text.isEmpty) return;
    if (overrideText == null) _msgCtrl.clear();

    widget.appState.sendWs({
      'type': 'typing',
      'matchId': widget.matchId,
      'targetUserId': widget.otherUser.id,
      'payload': {'isTyping': false},
    });

    try {
      final res = await widget.appState.api.post('/api/chats/${widget.matchId}/messages', {
        'content': text,
      });
      final msg = ChatMessage.fromJson(res['message'] as Map<String, dynamic>);
      if (mounted) {
        setState(() {
          _messages.add(msg);
          _wingmanSuggestions = [];
        });
        _scrollToBottom();
      }
    } catch (_) {}
  }

  Future<void> _startRecording() async {
    try {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission is required to record voice notes.')),
          );
        }
        return;
      }

      String path = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      if (!kIsWeb) {
        final dir = await getTemporaryDirectory();
        path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      }

      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      _recordTimer?.cancel();
      setState(() {
        _isRecording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start recording: $e')),
        );
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _sendRecording() async {
    _recordTimer?.cancel();
    final duration = _recordSeconds < 1 ? 1 : _recordSeconds;
    setState(() {
      _isRecording = false;
      _uploadingVoice = true;
    });

    try {
      final path = await _recorder.stop();
      if (path == null || path.isEmpty) {
        throw Exception('No audio recorded');
      }
      final res = await widget.appState.api.uploadVoiceMessage(
        matchId: widget.matchId,
        audioFile: XFile(path),
        durationSeconds: duration,
      );
      final msg = ChatMessage.fromJson(res['message'] as Map<String, dynamic>);
      if (mounted) {
        setState(() => _messages.add(msg));
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice note failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingVoice = false;
          _recordSeconds = 0;
        });
      }
    }
  }

  Future<void> _togglePlayVoice(ChatMessage m) async {
    if (_playingMsgId == m.id) {
      await _player.stop();
      setState(() => _playingMsgId = null);
      return;
    }
    final audioPath = (m.metadata['audioUrl'] ?? '') as String;
    if (audioPath.isEmpty) return;
    final url = audioPath.startsWith('/') ? '${widget.appState.api.baseUrl}$audioPath' : audioPath;
    await _player.stop();
    await _player.play(UrlSource(url));
    if (mounted) setState(() => _playingMsgId = m.id);
  }

  Future<void> _toggleVanishMode() async {
    final next = !_vanishMode;
    try {
      await widget.appState.api.post('/api/chats/${widget.matchId}/vanish', {'enabled': next});
      if (!mounted) return;
      setState(() {
        _vanishMode = next;
        if (!next) _messages.removeWhere((m) => m.isVanish);
      });
    } catch (_) {}
  }

  Future<void> _askWingman() async {
    setState(() {
      _loadingWingman = true;
      _wingmanNotice = null;
    });
    try {
      final res = await widget.appState.api.post('/api/chats/${widget.matchId}/ai/wingman');
      setState(() {
        _wingmanSuggestions = List<String>.from(res['suggestions'] ?? const []);
      });
    } on ApiException catch (e) {
      setState(() => _wingmanNotice = e.message);
    } finally {
      if (mounted) setState(() => _loadingWingman = false);
    }
  }

  void _startVideoCall() {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => VideoCallScreen(
          appState: widget.appState,
          matchId: widget.matchId,
          otherUser: widget.otherUser,
          isCaller: true,
        ),
      ),
    );
  }

  String _formatSeconds(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final myId = widget.appState.currentUser?.id;

    return Scaffold(
      backgroundColor: _vanishMode ? const Color(0xFF141512) : Date2Colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Thread Header with direct Vanish Mode toggle + Video Call + Menu
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _vanishMode ? const Color(0xFF141512) : Date2Colors.canvas,
                border: Border(
                  bottom: BorderSide(
                    color: _vanishMode ? Colors.white12 : Date2Colors.border,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Date2IconButton(
                    icon: Icons.arrow_back_rounded,
                    backgroundColor: _vanishMode ? Colors.white10 : Date2Colors.surface,
                    iconColor: _vanishMode ? Date2Colors.canvas : Date2Colors.ink,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 10),
                  ClipOval(
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Date2NetworkImage(
                        url: widget.otherUser.primaryPhoto,
                        baseUrl: widget.appState.api.baseUrl,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.otherUser.firstName,
                          style: Date2Type.label(
                            _vanishMode ? Date2Colors.canvas : Date2Colors.ink,
                          ),
                        ),
                        Text(
                          _otherTyping
                              ? 'Typing...'
                              : _vanishMode
                                  ? 'Vanish Mode ON'
                                  : 'Your match',
                          style: Date2Type.small(
                            _vanishMode ? Date2Colors.action : Date2Colors.muted,
                          ).copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Date2IconButton(
                    icon: _vanishMode ? Icons.visibility_off_rounded : Icons.visibility_off_outlined,
                    backgroundColor: _vanishMode ? Date2Colors.action : Date2Colors.surface,
                    iconColor: Date2Colors.ink,
                    onTap: _toggleVanishMode,
                  ),
                  const SizedBox(width: 6),
                  Date2IconButton(
                    icon: Icons.videocam_outlined,
                    backgroundColor: _vanishMode ? Colors.white10 : Date2Colors.surface,
                    iconColor: _vanishMode ? Date2Colors.canvas : Date2Colors.ink,
                    onTap: _startVideoCall,
                  ),
                  const SizedBox(width: 6),
                  Date2IconButton(
                    icon: Icons.more_vert_rounded,
                    backgroundColor: _vanishMode ? Colors.white10 : Date2Colors.surface,
                    iconColor: _vanishMode ? Date2Colors.canvas : Date2Colors.ink,
                    onTap: _showThreadMenu,
                  ),
                ],
              ),
            ),

            if (_vanishMode)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Date2Colors.action.withValues(alpha: 0.14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.visibility_off_rounded, size: 14, color: Date2Colors.action),
                    const SizedBox(width: 6),
                    Text(
                      'Vanish Mode active — messages clear when turned off',
                      style: Date2Type.small(Date2Colors.action).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),

            // Messages list
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Date2Colors.ink))
                  : ListView(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      children: [
                        Center(
                          child: Container(
                            margin: const EdgeInsets.only(bottom: Date2Spacing.s16),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: _vanishMode ? Colors.white10 : Date2Colors.surface,
                              borderRadius: BorderRadius.circular(Date2Radius.r16),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'YOU MATCHED WITH ${widget.otherUser.firstName.toUpperCase()}',
                                  style: Date2Type.eyebrow(
                                    _vanishMode ? Date2Colors.action : Date2Colors.muted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.otherUser.interests.isNotEmpty
                                      ? 'You both like ${widget.otherUser.interests.first.toLowerCase()}.'
                                      : 'Say hello!',
                                  style: Date2Type.small(
                                    _vanishMode ? Colors.white70 : Date2Colors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        for (final m in _messages) _buildBubble(m, m.senderId == myId),
                      ],
                    ),
            ),

            // Composer / Voice Recorder Bar with AI Wingman pop-up button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: _isRecording
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Date2Colors.dangerSoft,
                        borderRadius: BorderRadius.circular(Date2Radius.pill),
                        border: Border.all(color: Date2Colors.danger.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.fiber_manual_record_rounded, color: Date2Colors.danger, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'Recording ${_formatSeconds(_recordSeconds)}',
                            style: Date2Type.label(Date2Colors.danger),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: _cancelRecording,
                            child: Text('Cancel', style: Date2Type.small(Date2Colors.muted)),
                          ),
                          const SizedBox(width: 6),
                          Date2IconButton(
                            icon: Icons.arrow_upward_rounded,
                            backgroundColor: Date2Colors.action,
                            iconColor: Date2Colors.ink,
                            size: 38,
                            onTap: _sendRecording,
                          ),
                        ],
                      ),
                    )
                  : Row(
                      children: [
                        Date2IconButton(
                          icon: Icons.add_rounded,
                          backgroundColor: _vanishMode ? Colors.white10 : Date2Colors.surface,
                          iconColor: _vanishMode ? Date2Colors.canvas : Date2Colors.ink,
                          size: 42,
                          onTap: _showAttachmentSheet,
                        ),
                        const SizedBox(width: 6),
                        Date2IconButton(
                          icon: Icons.auto_awesome_rounded,
                          backgroundColor: Date2Colors.limeSoft,
                          iconColor: Date2Colors.ink,
                          size: 42,
                          onTap: _showWingmanPopup,
                        ),
                        const SizedBox(width: 6),
                        Date2IconButton(
                          icon: _uploadingVoice ? Icons.hourglass_top_rounded : Icons.mic_none_rounded,
                          backgroundColor: _vanishMode ? Colors.white10 : Date2Colors.surface,
                          iconColor: _vanishMode ? Date2Colors.canvas : Date2Colors.ink,
                          size: 42,
                          onTap: _uploadingVoice ? null : _startRecording,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _msgCtrl,
                            style: Date2Type.body(_vanishMode ? Date2Colors.canvas : Date2Colors.ink),
                            onChanged: (v) {
                              widget.appState.sendWs({
                                'type': 'typing',
                                'matchId': widget.matchId,
                                'targetUserId': widget.otherUser.id,
                                'payload': {'isTyping': v.isNotEmpty},
                              });
                            },
                            onSubmitted: (_) => _sendMessage(),
                            decoration: InputDecoration(
                              hintText: _vanishMode ? 'Vanish message...' : 'Write a message…',
                              hintStyle: Date2Type.body(Date2Colors.muted),
                              filled: true,
                              fillColor: _vanishMode ? Colors.white10 : Date2Colors.surface,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(Date2Radius.pill),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Date2IconButton(
                          icon: Icons.arrow_upward_rounded,
                          backgroundColor: Date2Colors.action,
                          iconColor: Date2Colors.ink,
                          size: 44,
                          onTap: () => _sendMessage(),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(ChatMessage m, bool isMine) {
    final bg = isMine
        ? Date2Colors.action
        : (_vanishMode ? Colors.white12 : Date2Colors.surface);
    final fg = isMine
        ? Date2Colors.ink
        : (_vanishMode ? Date2Colors.canvas : Date2Colors.ink);

    final isVoice = m.messageType == 'voice';
    final isPlaying = _playingMsgId == m.id;
    final duration = (m.metadata['durationSeconds'] ?? 1) as int;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.74),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(Date2Radius.r20),
            topRight: const Radius.circular(Date2Radius.r20),
            bottomLeft: Radius.circular(isMine ? Date2Radius.r20 : 4),
            bottomRight: Radius.circular(isMine ? 4 : Date2Radius.r20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isVoice)
              InkWell(
                onTap: () => _togglePlayVoice(m),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isMine ? Date2Colors.ink : Date2Colors.action,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: isMine ? Date2Colors.action : Date2Colors.ink,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Voice note', style: Date2Type.label(fg)),
                        Text(_formatSeconds(duration), style: Date2Type.small(fg.withValues(alpha: 0.75))),
                      ],
                    ),
                  ],
                ),
              )
            else
              Text(m.content, style: Date2Type.body(fg)),
            if (m.isVanish) ...[
              const SizedBox(height: 2),
              Text('Vanish', style: Date2Type.eyebrow(fg.withValues(alpha: 0.6))),
            ],
            if (isMine && _messages.isNotEmpty && m.id == _messages.last.id) ...[
              const SizedBox(height: 2),
              Text(
                m.readAt != null ? 'Read' : 'Sent',
                style: Date2Type.eyebrow(fg.withValues(alpha: 0.55)).copyWith(fontSize: 9),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showWingmanPopup() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Date2Colors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Date2Spacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('KEEP IT GOING · AI WINGMAN', style: Date2Type.eyebrow(Date2Colors.ink)),
                    GestureDetector(
                      onTap: _loadingWingman
                          ? null
                          : () async {
                              setModalState(() {});
                              await _askWingman();
                              if (ctx.mounted) setModalState(() {});
                            },
                      child: Text(
                        _loadingWingman ? 'Thinking...' : 'Ask Wingman ✦',
                        style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Date2Spacing.s8),
                Text('Wingman ideas for ${widget.otherUser.firstName}', style: Date2Type.heading()),
                const SizedBox(height: Date2Spacing.s12),
                if (_wingmanNotice != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(Date2Spacing.s12),
                    decoration: BoxDecoration(
                      color: Date2Colors.dangerSoft,
                      borderRadius: BorderRadius.circular(Date2Radius.r12),
                    ),
                    child: Text(_wingmanNotice!, style: Date2Type.small(Date2Colors.danger)),
                  )
                else if (_wingmanSuggestions.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(Date2Spacing.s16),
                    decoration: BoxDecoration(
                      color: Date2Colors.limeSoft,
                      borderRadius: BorderRadius.circular(Date2Radius.r16),
                      border: Border.all(color: Date2Colors.border),
                    ),
                    child: Text(
                      'Tap "Ask Wingman ✦" to generate reply ideas, or tap below to use a quick icebreaker.',
                      style: Date2Type.small(Date2Colors.ink),
                    ),
                  ),
                const SizedBox(height: Date2Spacing.s8),
                for (final s in (_wingmanSuggestions.isNotEmpty
                    ? _wingmanSuggestions
                    : [
                        'Ask ${widget.otherUser.firstName} what’s on their watchlist.',
                        'Want to grab coffee and compare favorite spots this weekend?',
                      ]))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Date2Radius.r12),
                      onTap: () {
                        _msgCtrl.text = s;
                        _msgCtrl.selection = TextSelection.fromPosition(
                          TextPosition(offset: s.length),
                        );
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Date2Colors.surface,
                          borderRadius: BorderRadius.circular(Date2Radius.r12),
                          border: Border.all(color: Date2Colors.border),
                        ),
                        child: Text(s, style: Date2Type.small(Date2Colors.ink)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAttachmentSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Date2Colors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Date2Spacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Share in chat', style: Date2Type.heading()),
              const SizedBox(height: Date2Spacing.s12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_outlined),
                title: Text('Photo', style: Date2Type.label()),
                subtitle: Text('Pick a photo from your gallery', style: Date2Type.small()),
                onTap: () async {
                  Navigator.pop(context);
                  final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
                  if (file != null) {
                    try {
                      final url = await widget.appState.api.uploadPhoto(file);
                      _sendMessage('Shared a photo: $url');
                    } catch (_) {}
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_on_outlined),
                title: Text('Public Meetup Pin', style: Date2Type.label()),
                subtitle: Text('Share a safe public cafe or park spot', style: Date2Type.small()),
                onTap: () {
                  Navigator.pop(context);
                  _sendMessage('📍 Public Meetup Pin: Blue Bottle Coffee, Berry St, Brooklyn');
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text('Proposed Date Itinerary', style: Date2Type.label()),
                subtitle: Text('Open AI Date Planner', style: Date2Type.small()),
                onTap: () {
                  Navigator.pop(context);
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Date2Colors.canvas,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
                    ),
                    builder: (_) => AiDatePlannerSheet(
                      appState: widget.appState,
                      matchId: widget.matchId,
                      otherUser: widget.otherUser,
                      onSendPlan: (summary) => _sendMessage(summary),
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.sports_esports_outlined),
                title: Text('Icebreaker Game', style: Date2Type.label()),
                subtitle: Text('Start a game together', style: Date2Type.small()),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => IcebreakerGamesScreen(
                        appState: widget.appState,
                        matchId: widget.matchId,
                        otherUser: widget.otherUser,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showThreadMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Date2Colors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Date2Spacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.visibility_off_outlined),
                title: Text(_vanishMode ? 'Turn off Vanish Mode' : 'Turn on Vanish Mode',
                    style: Date2Type.label()),
                subtitle: Text('Messages disappear when Vanish Mode is turned off',
                    style: Date2Type.small()),
                onTap: () {
                  Navigator.pop(context);
                  _toggleVanishMode();
                },
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: Text('AI Date Planner', style: Date2Type.label()),
                subtitle: Text('Plan a personalized date with ${widget.otherUser.firstName}',
                    style: Date2Type.small()),
                onTap: () {
                  Navigator.pop(context);
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Date2Colors.canvas,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
                    ),
                    builder: (_) => AiDatePlannerSheet(
                      appState: widget.appState,
                      matchId: widget.matchId,
                      otherUser: widget.otherUser,
                      onSendPlan: (summary) => _sendMessage(summary),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.sports_esports_outlined),
                title: Text('Icebreaker games', style: Date2Type.label()),
                subtitle: Text('This or That · Two Truths & a Lie', style: Date2Type.small()),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => IcebreakerGamesScreen(
                        appState: widget.appState,
                        matchId: widget.matchId,
                        otherUser: widget.otherUser,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: Date2Colors.danger),
                title: Text('Report ${widget.otherUser.firstName}',
                    style: Date2Type.label(Date2Colors.danger)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReportProfileScreen(
                        appState: widget.appState,
                        targetUser: widget.otherUser,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.block_rounded, color: Date2Colors.danger),
                title: Text('Block ${widget.otherUser.firstName}',
                    style: Date2Type.label(Date2Colors.danger)),
                onTap: () async {
                  await widget.appState.api
                      .post('/api/safety/block', {'targetUserId': widget.otherUser.id});
                  if (mounted) {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
