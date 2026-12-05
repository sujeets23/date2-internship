import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../auth/email_otp_screen.dart';
import '../auth/verification_screen.dart';
import '../safety/privacy_safety_screen.dart';
import '../subscription/subscription_screen.dart';

class SettingsScreen extends StatefulWidget {
  final AppState appState;

  const SettingsScreen({super.key, required this.appState});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _updateSetting({bool? notifyMatches, bool? notifyMessages}) async {
    final res = await widget.appState.api.put('/api/profile/settings', {
      if (notifyMatches != null) 'notifyMatches': notifyMatches,
      if (notifyMessages != null) 'notifyMessages': notifyMessages,
    });
    widget.appState.updateUser(Date2User.fromJson(res['user'] as Map<String, dynamic>));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: Date2IconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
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
                    Text('Settings', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Make date² work the way you want it to.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Text('Account', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    _SettingsCard(
                      children: [
                        _NavRow(
                          title: 'Membership',
                          subtitle: user.hasActiveSubscription
                              ? 'Active (${user.subscriptionPlan == 'plan_50' ? '₹50 / month' : user.subscriptionPlan == 'plan_100' ? '₹100 / month' : user.subscriptionPlan})'
                              : 'No active plan — ₹50 or ₹100/mo',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SubscriptionScreen(appState: widget.appState),
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: Date2Colors.border),
                        _NavRow(
                          title: 'Email verification',
                          subtitle: user.emailVerified ? '${user.email} (Verified)' : '${user.email} (Unverified)',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EmailOtpScreen(
                                appState: widget.appState,
                                onContinue: () => Navigator.pop(context),
                              ),
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: Date2Colors.border),
                        _NavRow(
                          title: 'Face & ID verification',
                          subtitle: 'Status: ${user.kycStatus.replaceAll('_', ' ')}',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => VerificationScreen(appState: widget.appState),
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: Date2Colors.border),
                        _NavRow(
                          title: 'Privacy & safety',
                          subtitle: 'Profile visibility and blocked accounts',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PrivacySafetyScreen(appState: widget.appState),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Text('Notifications', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    _SettingsCard(
                      children: [
                        SwitchListTile(
                          value: user.notifyMatches,
                          activeThumbColor: Date2Colors.ink,
                          activeTrackColor: Date2Colors.action,
                          title: Text('New matches', style: Date2Type.label()),
                          subtitle: Text('When someone matches with you', style: Date2Type.small()),
                          onChanged: (v) => _updateSetting(notifyMatches: v),
                        ),
                        const Divider(height: 1, color: Date2Colors.border),
                        SwitchListTile(
                          value: user.notifyMessages,
                          activeThumbColor: Date2Colors.ink,
                          activeTrackColor: Date2Colors.action,
                          title: Text('Messages', style: Date2Type.label()),
                          subtitle: Text('Alerts for new chats', style: Date2Type.small()),
                          onChanged: (v) => _updateSetting(notifyMessages: v),
                        ),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Text('Support', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    _SettingsCard(
                      children: [
                        _NavRow(
                          title: 'Help center',
                          subtitle: 'Get answers or contact support',
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                title: const Text('Date² Help Center'),
                                content: const Text(
                                  'For account safety, verification, or bug reports, reach out to support@date2.app.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Close'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, color: Date2Colors.border),
                        _NavRow(
                          title: 'About Date²',
                          subtitle: 'Version 1.0 · Good design. Better dates.',
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('About Date²'),
                              content: const Text('Date² (Date Square) — Intentional dating with verified profiles, AI Wingman, and safer first meetings.'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: Date2Colors.border),
                        _NavRow(
                          title: 'Terms of Service & Privacy Policy',
                          subtitle: 'How we protect your data and safety',
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Terms & Privacy'),
                              content: const Text('All verification documents and private preferences are access-controlled and never shared publicly without consent.'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Log out',
                      variant: Date2ButtonVariant.destructive,
                      leadingIcon: Icons.logout_rounded,
                      onPressed: () async {
                        await widget.appState.logout();
                        if (context.mounted) {
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        }
                      },
                    ),
                    const SizedBox(height: Date2Spacing.s32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Date2Colors.surface,
        borderRadius: BorderRadius.circular(Date2Radius.r16),
        border: Border.all(color: Date2Colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _NavRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavRow({required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(title, style: Date2Type.label()),
      subtitle: Text(subtitle, style: Date2Type.small()),
      trailing: const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
    );
  }
}
