import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class MatchModalScreen extends StatelessWidget {
  final AppState appState;
  final Date2User matchedUser;
  final VoidCallback onMessage;
  final VoidCallback onKeepExploring;

  const MatchModalScreen({
    super.key,
    required this.appState,
    required this.matchedUser,
    required this.onMessage,
    required this.onKeepExploring,
  });

  @override
  Widget build(BuildContext context) {
    final me = appState.currentUser;
    final shared = me?.interests
            .where((i) => matchedUser.interests.contains(i))
            .toList() ??
        [];

    return Scaffold(
      backgroundColor: Date2Colors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24, vertical: Date2Spacing.s12),
          child: Column(
            children: [
              Date2TopBar(
                showLogo: false,
                leading: const Date2Logo(size: 22),
                trailing: Date2IconButton(
                  icon: Icons.close_rounded,
                  onTap: onKeepExploring,
                ),
              ),
              const SizedBox(height: Date2Spacing.s12),
              // Large #E3FF85 Lime Hero Card matching PDF Frame 6
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Date2Spacing.s24),
                  decoration: BoxDecoration(
                    color: Date2Colors.action,
                    borderRadius: BorderRadius.circular(Date2Radius.r32),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF2E7E),
                          borderRadius: BorderRadius.circular(Date2Radius.pill),
                        ),
                        child: Text('✦ NEW MATCH', style: Date2Type.eyebrow(Date2Colors.canvas)),
                      ),
                      const SizedBox(height: Date2Spacing.s12),
                      Text('It’s a match!', style: Date2Type.title()),
                      const SizedBox(height: Date2Spacing.s24),
                      // Tilted overlapping polaroid-style photo cards
                      SizedBox(
                        height: 170,
                        width: 260,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              left: 16,
                              child: Transform.rotate(
                                angle: -0.10,
                                child: _PhotoTile(
                                  url: me?.primaryPhoto ?? '',
                                  label: me?.firstName ?? 'Alex',
                                  baseUrl: appState.api.baseUrl,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 16,
                              child: Transform.rotate(
                                angle: 0.10,
                                child: _PhotoTile(
                                  url: matchedUser.primaryPhoto,
                                  label: matchedUser.firstName,
                                  baseUrl: appState.api.baseUrl,
                                ),
                              ),
                            ),
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Date2Colors.link,
                                shape: BoxShape.circle,
                                border: Border.all(color: Date2Colors.canvas, width: 3),
                              ),
                              child: const Icon(Icons.favorite_rounded, size: 18, color: Date2Colors.canvas),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Date2Spacing.s24),
                      Text(
                        'You and ${matchedUser.firstName} liked each other.',
                        style: Date2Type.label(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Say hello and see where it goes.',
                        style: Date2Type.small(Date2Colors.ink.withValues(alpha: 0.75)),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Date2Spacing.s16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Date2Colors.surface,
                  borderRadius: BorderRadius.circular(Date2Radius.r16),
                  border: Border.all(color: Date2Colors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.photo_camera_outlined, size: 16, color: Date2Colors.muted),
                    const SizedBox(width: 8),
                    Text(
                      shared.isNotEmpty
                          ? 'You both love ${shared.first.toLowerCase()}.'
                          : 'You both matched on Date².',
                      style: Date2Type.small(Date2Colors.ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Date2Spacing.s12),
              Date2Button(
                label: 'Message ${matchedUser.firstName}',
                leadingIcon: Icons.chat_bubble_outline_rounded,
                onPressed: onMessage,
              ),
              const SizedBox(height: Date2Spacing.s8),
              Date2Button(
                label: 'Keep exploring',
                variant: Date2ButtonVariant.secondary,
                onPressed: onKeepExploring,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final String url;
  final String label;
  final String baseUrl;

  const _PhotoTile({
    required this.url,
    required this.label,
    required this.baseUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 108,
          height: 122,
          decoration: BoxDecoration(
            color: Date2Colors.surface,
            borderRadius: BorderRadius.circular(Date2Radius.r20),
            border: Border.all(color: Date2Colors.canvas, width: 3.5),
            boxShadow: [
              BoxShadow(
                color: Date2Colors.ink.withValues(alpha: 0.14),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Date2NetworkImage(url: url, baseUrl: baseUrl),
        ),
        const SizedBox(height: 6),
        Text(label, style: Date2Type.small(Date2Colors.ink).copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
