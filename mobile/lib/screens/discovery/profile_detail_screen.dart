import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/demo_profiles.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../chat/chat_thread_screen.dart';
import '../safety/report_profile_screen.dart';

class ProfileDetailScreen extends StatefulWidget {
  final AppState appState;
  final Date2User profile;
  final bool isPreview;
  final bool isMatched;
  final void Function(String matchId, Date2User user)? onOpenChat;

  const ProfileDetailScreen({
    super.key,
    required this.appState,
    required this.profile,
    this.isPreview = false,
    this.isMatched = false,
    this.onOpenChat,
  });

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  final _pageCtrl = PageController();
  int _photoIndex = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _openFullscreenGallery(int initialIndex) {
    final photos = widget.profile.photos;
    if (photos.isEmpty) return;
    showDialog(
      context: context,
      barrierColor: Date2Colors.ink,
      builder: (_) => Scaffold(
        backgroundColor: Date2Colors.ink,
        body: SafeArea(
          child: Stack(
            children: [
              PageView.builder(
                controller: PageController(initialPage: initialIndex),
                itemCount: photos.length,
                itemBuilder: (_, i) => InteractiveViewer(
                  child: Center(
                    child: Date2NetworkImage(
                      url: photos[i],
                      baseUrl: widget.appState.api.baseUrl,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 16,
                child: Date2IconButton(
                  icon: Icons.close_rounded,
                  onTap: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Date2User? get _fallbackDemo {
    for (final d in DemoProfiles.exploreProfiles) {
      if (d.id == widget.profile.id) return d;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final demo = _fallbackDemo;
    final photos = profile.photos;
    final bioText = profile.bio.trim().isNotEmpty ? profile.bio : (demo?.bio ?? '');
    final lookingFor = profile.lookingFor.isNotEmpty ? profile.lookingFor : (demo?.lookingFor ?? const <String>[]);
    final myInterests = Set<String>.from(widget.appState.currentUser?.interests ?? const []);
    final extraPrompts = DemoProfiles.extraPromptsFor(profile.id);
    final showChatActive = widget.isMatched || DemoProfiles.existingMatchIds.contains(profile.id);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: Date2IconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
              trailing: widget.isPreview
                  ? null
                  : Date2IconButton(
                      icon: Icons.more_horiz_rounded,
                      onTap: () => _showSafetySheet(context),
                    ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isPreview
                          ? 'PROFILE PREVIEW · ${profile.city.toUpperCase()}'
                          : 'DISCOVER · ${profile.distanceMiles} MILES AWAY',
                      style: Date2Type.eyebrow(),
                    ),
                    const SizedBox(height: Date2Spacing.s12),

                    // Single swipeable cover gallery (no duplicate photo frames below)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Date2Radius.r24),
                      child: SizedBox(
                        height: 410,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (photos.isEmpty)
                              Container(
                                color: Date2Colors.surface,
                                child: const Icon(Icons.person_outline_rounded, size: 56, color: Date2Colors.muted),
                              )
                            else
                              PageView.builder(
                                controller: _pageCtrl,
                                itemCount: photos.length,
                                onPageChanged: (i) => setState(() => _photoIndex = i),
                                itemBuilder: (_, i) => GestureDetector(
                                  onTap: () => _openFullscreenGallery(i),
                                  child: Date2NetworkImage(
                                    url: photos[i],
                                    baseUrl: widget.appState.api.baseUrl,
                                    alignment: Alignment.topCenter,
                                  ),
                                ),
                              ),
                            if (photos.length > 1) ...[
                              Positioned(
                                top: 14,
                                right: 14,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Date2Colors.ink.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(Date2Radius.pill),
                                  ),
                                  child: Text(
                                    '${_photoIndex + 1} of ${photos.length}',
                                    style: Date2Type.eyebrow(Date2Colors.canvas),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 14,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(photos.length, (i) {
                                    final active = i == _photoIndex;
                                    return AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      margin: const EdgeInsets.symmetric(horizontal: 3),
                                      width: active ? 20 : 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: active
                                            ? Date2Colors.action
                                            : Date2Colors.canvas.withValues(alpha: 0.65),
                                        borderRadius: BorderRadius.circular(Date2Radius.pill),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s16),

                    // Name, age, verified badge, location & pronouns
                    Row(
                      children: [
                        Text(
                          '${profile.firstName}, ${profile.age ?? 27}',
                          style: Date2Type.title(),
                        ),
                        if (profile.kycStatus == 'verified') ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.verified_rounded, color: Date2Colors.ink, size: 22),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${profile.city}${profile.pronouns.isNotEmpty ? ' · ${profile.pronouns}' : ''}',
                      style: Date2Type.small(Date2Colors.muted),
                    ),

                    // About Me section
                    if (bioText.isNotEmpty) ...[
                      const SizedBox(height: Date2Spacing.s16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s16),
                        decoration: BoxDecoration(
                          color: Date2Colors.surface,
                          borderRadius: BorderRadius.circular(Date2Radius.r16),
                          border: Border.all(color: Date2Colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ABOUT ME', style: Date2Type.eyebrow()),
                            const SizedBox(height: 6),
                            Text(bioText, style: Date2Type.body()),
                          ],
                        ),
                      ),
                    ],

                    // Dating intentions & quick basics
                    if (lookingFor.isNotEmpty) ...[
                      const SizedBox(height: Date2Spacing.s16),
                      Text('LOOKING FOR', style: Date2Type.eyebrow()),
                      const SizedBox(height: Date2Spacing.s8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: lookingFor
                            .map((intent) => Date2Chip(label: intent, selected: false))
                            .toList(),
                      ),
                    ],

                    // Interests with shared highlight
                    if (profile.interests.isNotEmpty) ...[
                      const SizedBox(height: Date2Spacing.s16),
                      Text('INTERESTS', style: Date2Type.eyebrow()),
                      const SizedBox(height: Date2Spacing.s8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: profile.interests.map((i) {
                          final isShared = !widget.isPreview && myInterests.contains(i);
                          return Date2Chip(
                            label: isShared ? '✦ $i' : i,
                            selected: isShared,
                          );
                        }).toList(),
                      ),
                    ],

                    // Answered Prompts
                    if (profile.promptAnswer.isNotEmpty) ...[
                      const SizedBox(height: Date2Spacing.s16),
                      _PromptCard(
                        question: profile.promptQuestion,
                        answer: profile.promptAnswer,
                        highlight: true,
                      ),
                    ],
                    for (final entry in extraPrompts.entries) ...[
                      const SizedBox(height: Date2Spacing.s12),
                      _PromptCard(
                        question: entry.key,
                        answer: entry.value,
                      ),
                    ],
                    const SizedBox(height: Date2Spacing.s24),
                  ],
                ),
              ),
            ),
            if (!widget.isPreview)
              Container(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                decoration: const BoxDecoration(
                  color: Date2Colors.canvas,
                  border: Border(top: BorderSide(color: Date2Colors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Date2Button(
                        label: 'Pass',
                        variant: Date2ButtonVariant.secondary,
                        onPressed: () => Navigator.pop(context, 'pass'),
                      ),
                    ),
                    if (showChatActive) ...[
                      const SizedBox(width: Date2Spacing.s8),
                      Expanded(
                        child: Date2Button(
                          label: 'Chat',
                          leadingIcon: Icons.chat_bubble_outline_rounded,
                          variant: Date2ButtonVariant.secondary,
                          onPressed: () async {
                            if (widget.appState.currentUser?.id == 'preview-user' ||
                                widget.appState.api.token == null) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatThreadScreen(
                                    appState: widget.appState,
                                    matchId: 'preview-${profile.id}',
                                    otherUser: profile,
                                  ),
                                ),
                              );
                              return;
                            }
                            try {
                              final res = await widget.appState.api.post('/api/chats/with/${profile.id}');
                              if (!context.mounted) return;
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatThreadScreen(
                                    appState: widget.appState,
                                    matchId: res['matchId'] as String,
                                    otherUser: profile,
                                  ),
                                ),
                              );
                            } catch (_) {}
                          },
                        ),
                      ),
                    ],
                    const SizedBox(width: Date2Spacing.s8),
                    Expanded(
                      child: Date2Button(
                        label: 'Like ${profile.firstName}',
                        onPressed: () => Navigator.pop(context, 'like'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showSafetySheet(BuildContext context) {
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
                leading: const Icon(Icons.flag_outlined, color: Date2Colors.danger),
                title: Text('Report ${widget.profile.firstName}', style: Date2Type.label(Date2Colors.danger)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReportProfileScreen(appState: widget.appState, targetUser: widget.profile),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.block_rounded, color: Date2Colors.ink),
                title: Text('Block ${widget.profile.firstName}', style: Date2Type.label()),
                onTap: () async {
                  if (widget.appState.api.token != null) {
                    await widget.appState.api.post('/api/safety/block', {'targetUserId': widget.profile.id});
                  }
                  if (context.mounted) {
                    Navigator.pop(context);
                    Navigator.pop(context, 'pass');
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

class _PromptCard extends StatelessWidget {
  final String question;
  final String answer;
  final bool highlight;

  const _PromptCard({
    required this.question,
    required this.answer,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Date2Spacing.s16),
      decoration: BoxDecoration(
        color: highlight ? Date2Colors.limeSoft : Date2Colors.surface,
        borderRadius: BorderRadius.circular(Date2Radius.r16),
        border: Border.all(color: Date2Colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.toUpperCase(), style: Date2Type.eyebrow()),
          const SizedBox(height: 6),
          Text(answer, style: Date2Type.body()),
        ],
      ),
    );
  }
}
