import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../auth/verification_screen.dart';
import '../discovery/match_modal_screen.dart';
import '../discovery/profile_detail_screen.dart';
import '../../models/models.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AppState appState;

  const ProfileScreen({super.key, required this.appState});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    if (user == null) return const SizedBox.shrink();

    final strength = user.profileStrength;

    return SafeArea(
      child: Column(
        children: [
          Date2TopBar(
            trailing: Date2IconButton(
              icon: Icons.settings_outlined,
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => SettingsScreen(appState: widget.appState)),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('YOUR SPACE', style: Date2Type.eyebrow()),
                  const SizedBox(height: Date2Spacing.s4),
                  Text('Profile', style: Date2Type.title()),
                  const SizedBox(height: Date2Spacing.s4),
                  Text('Make it feel like you.', style: Date2Type.body(Date2Colors.muted)),
                  const SizedBox(height: Date2Spacing.s16),
                  Container(
                    padding: const EdgeInsets.all(Date2Spacing.s16),
                    decoration: BoxDecoration(
                      color: Date2Colors.surface,
                      borderRadius: BorderRadius.circular(Date2Radius.r20),
                      border: Border.all(color: Date2Colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('THIS IS YOU', style: Date2Type.eyebrow()),
                        const SizedBox(height: Date2Spacing.s12),
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(Date2Radius.r16),
                              child: SizedBox(
                                width: 68,
                                height: 68,
                                child: Date2NetworkImage(
                                  url: user.primaryPhoto,
                                  baseUrl: widget.appState.api.baseUrl,
                                ),
                              ),
                            ),
                            const SizedBox(width: Date2Spacing.s16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${user.firstName}, ${user.age ?? 28}',
                                        style: Date2Type.heading(),
                                      ),
                                      if (user.kycStatus == 'verified') ...[
                                        const SizedBox(width: 6),
                                        const Icon(Icons.verified_rounded, size: 18, color: Date2Colors.ink),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(user.city, style: Date2Type.small(Date2Colors.muted)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Date2Spacing.s16),
                        Date2Button(
                          label: 'Edit profile',
                          height: 42,
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => EditProfileScreen(appState: widget.appState),
                              ),
                            );
                            if (mounted) setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Date2Spacing.s16),
                  Container(
                    padding: const EdgeInsets.all(Date2Spacing.s16),
                    decoration: BoxDecoration(
                      color: Date2Colors.canvas,
                      borderRadius: BorderRadius.circular(Date2Radius.r16),
                      border: Border.all(color: Date2Colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Profile strength', style: Date2Type.label()),
                            Text('$strength%', style: Date2Type.label()),
                          ],
                        ),
                        const SizedBox(height: Date2Spacing.s8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(Date2Radius.pill),
                          child: LinearProgressIndicator(
                            value: strength / 100,
                            minHeight: 8,
                            backgroundColor: Date2Colors.surface,
                            valueColor: const AlwaysStoppedAnimation(Date2Colors.action),
                          ),
                        ),
                        const SizedBox(height: Date2Spacing.s8),
                        Text(
                          user.photos.length < 2
                              ? 'Add one more photo to finish your profile.'
                              : 'Looking great! Your profile is ready for real connections.',
                          style: Date2Type.small(Date2Colors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Date2Spacing.s16),
                  // Verification badge card
                  GestureDetector(
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => VerificationScreen(appState: widget.appState),
                        ),
                      );
                      if (mounted) setState(() {});
                    },
                    child: Container(
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      decoration: BoxDecoration(
                        color: Date2Colors.limeSoft,
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                        border: Border.all(color: Date2Colors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.verified_user_outlined, color: Date2Colors.ink),
                          const SizedBox(width: Date2Spacing.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Identity & face verification', style: Date2Type.label()),
                                Text(
                                  'Status: ${user.kycStatus.replaceAll('_', ' ')}',
                                  style: Date2Type.small(Date2Colors.muted),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Date2Spacing.s16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Interests', style: Date2Type.label()),
                      GestureDetector(
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EditProfileScreen(appState: widget.appState),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                        child: Text(
                          'Edit',
                          style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Date2Spacing.s8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: user.interests.map((i) => Date2Chip(label: i)).toList(),
                  ),
                  const SizedBox(height: Date2Spacing.s16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(Date2Spacing.s16),
                    decoration: BoxDecoration(
                      color: Date2Colors.surface,
                      borderRadius: BorderRadius.circular(Date2Radius.r16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.promptQuestion.toUpperCase(), style: Date2Type.eyebrow()),
                        const SizedBox(height: 6),
                        Text(
                          user.promptAnswer.isEmpty ? 'Add your opener prompt...' : user.promptAnswer,
                          style: Date2Type.body(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Date2Spacing.s16),
                  Date2Button(
                    label: 'Preview profile',
                    variant: Date2ButtonVariant.secondary,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProfileDetailScreen(
                            appState: widget.appState,
                            profile: user,
                            isPreview: true,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: Date2Spacing.s12),
                  Date2Button(
                    label: 'Preview Match Screen',
                    variant: Date2ButtonVariant.secondary,
                    onPressed: () {
                      const maya = Date2User(
                        id: 'user-maya',
                        firstName: 'Maya',
                        age: 27,
                        city: 'Brooklyn, NY',
                        interests: ['Film photos', 'Good coffee', 'Indie films'],
                        photos: [
                          'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=800&q=80',
                        ],
                      );
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          fullscreenDialog: true,
                          builder: (_) => MatchModalScreen(
                            appState: widget.appState,
                            matchedUser: maya,
                            onMessage: () => Navigator.pop(context),
                            onKeepExploring: () => Navigator.pop(context),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: Date2Spacing.s24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
