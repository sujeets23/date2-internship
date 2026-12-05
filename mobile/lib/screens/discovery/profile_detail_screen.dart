import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../chat/chat_thread_screen.dart';
import '../safety/report_profile_screen.dart';

class ProfileDetailScreen extends StatelessWidget {
  final AppState appState;
  final Date2User profile;
  final bool isPreview;

  const ProfileDetailScreen({
    super.key,
    required this.appState,
    required this.profile,
    this.isPreview = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: Date2IconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
              trailing: isPreview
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
                      'TODAY’S PICK · ${profile.distanceMiles} MILES AWAY',
                      style: Date2Type.eyebrow(),
                    ),
                    const SizedBox(height: Date2Spacing.s12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(Date2Radius.r24),
                      child: SizedBox(
                        height: 380,
                        width: double.infinity,
                        child: Date2NetworkImage(
                          url: profile.primaryPhoto,
                          baseUrl: appState.api.baseUrl,
                        ),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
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
                    const SizedBox(height: Date2Spacing.s16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: profile.interests
                          .map((i) => Date2Chip(label: i, selected: false))
                          .toList(),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    if (profile.promptAnswer.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s16),
                        decoration: BoxDecoration(
                          color: Date2Colors.limeSoft,
                          borderRadius: BorderRadius.circular(Date2Radius.r16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(profile.promptQuestion.toUpperCase(), style: Date2Type.eyebrow()),
                            const SizedBox(height: 6),
                            Text(profile.promptAnswer, style: Date2Type.body()),
                          ],
                        ),
                      ),
                    if (profile.photos.length > 1) ...[
                      const SizedBox(height: Date2Spacing.s16),
                      for (final extra in profile.photos.skip(1)) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(Date2Radius.r20),
                          child: SizedBox(
                            height: 280,
                            width: double.infinity,
                            child: Date2NetworkImage(
                              url: extra,
                              baseUrl: appState.api.baseUrl,
                            ),
                          ),
                        ),
                        const SizedBox(height: Date2Spacing.s12),
                      ],
                    ],
                    const SizedBox(height: Date2Spacing.s24),
                  ],
                ),
              ),
            ),
            if (!isPreview)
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
                    const SizedBox(width: Date2Spacing.s8),
                    Expanded(
                      child: Date2Button(
                        label: 'Chat',
                        leadingIcon: Icons.chat_bubble_outline_rounded,
                        variant: Date2ButtonVariant.secondary,
                        onPressed: () async {
                          try {
                            final res = await appState.api.post('/api/chats/with/${profile.id}');
                            if (!context.mounted) return;
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ChatThreadScreen(
                                  appState: appState,
                                  matchId: res['matchId'] as String,
                                  otherUser: profile,
                                ),
                              ),
                            );
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Log in with an active account to start a chat.')),
                              );
                            }
                          }
                        },
                      ),
                    ),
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
                title: Text('Report ${profile.firstName}', style: Date2Type.label(Date2Colors.danger)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReportProfileScreen(appState: appState, targetUser: profile),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.block_rounded, color: Date2Colors.ink),
                title: Text('Block ${profile.firstName}', style: Date2Type.label()),
                onTap: () async {
                  await appState.api.post('/api/safety/block', {'targetUserId': profile.id});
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
