import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class PrivacySafetyScreen extends StatefulWidget {
  final AppState appState;

  const PrivacySafetyScreen({super.key, required this.appState});

  @override
  State<PrivacySafetyScreen> createState() => _PrivacySafetyScreenState();
}

class _PrivacySafetyScreenState extends State<PrivacySafetyScreen> {
  List<Date2User> _blocked = [];

  @override
  void initState() {
    super.initState();
    _loadBlocked();
  }

  Future<void> _loadBlocked() async {
    try {
      final res = await widget.appState.api.get('/api/safety/blocked');
      if (mounted) {
        setState(() {
          _blocked = (res['blockedUsers'] as List)
              .map((e) => Date2User.fromJson(e as Map<String, dynamic>))
              .toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleVisibility(bool visible) async {
    final res = await widget.appState.api.put('/api/profile/settings', {
      'profileVisible': visible,
    });
    widget.appState.updateUser(Date2User.fromJson(res['user'] as Map<String, dynamic>));
    if (mounted) setState(() {});
  }

  void _showBlockedModal() {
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
                Text('Blocked accounts', style: Date2Type.heading()),
                const SizedBox(height: Date2Spacing.s12),
                if (_blocked.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Date2Spacing.s16),
                    child: Text('You haven’t blocked anyone.', style: Date2Type.body(Date2Colors.muted)),
                  )
                else
                  for (final u in _blocked)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${u.firstName}, ${u.age ?? ''}', style: Date2Type.label()),
                      trailing: TextButton(
                        onPressed: () async {
                          await widget.appState.api.delete('/api/safety/block/${u.id}');
                          await _loadBlocked();
                          setModalState(() {});
                        },
                        child: Text('Unblock', style: Date2Type.small(Date2Colors.link)),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.appState.currentUser?.profileVisible ?? true;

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
                    Text('Privacy & safety', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Decide how you show up and who can reach you.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Container(
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      decoration: BoxDecoration(
                        color: Date2Colors.limeSoft,
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                        border: Border.all(color: Date2Colors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text('Profile visibility', style: Date2Type.label()),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: visible ? Date2Colors.action : Date2Colors.surface,
                                        borderRadius: BorderRadius.circular(Date2Radius.pill),
                                      ),
                                      child: Text(
                                        visible ? 'Visible' : 'Paused',
                                        style: Date2Type.eyebrow(Date2Colors.ink),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'People who fit your discovery preferences can see your profile.',
                                  style: Date2Type.small(Date2Colors.muted),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: visible,
                            activeThumbColor: Date2Colors.ink,
                            activeTrackColor: Date2Colors.action,
                            onChanged: _toggleVisibility,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Text('Your privacy', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    Container(
                      decoration: BoxDecoration(
                        color: Date2Colors.surface,
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                        border: Border.all(color: Date2Colors.border),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            onTap: () => _toggleVisibility(!visible),
                            title: Text('Discovery visibility', style: Date2Type.label()),
                            subtitle: Text('Pause or resume showing up in Explore', style: Date2Type.small()),
                            trailing: const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
                          ),
                          const Divider(height: 1, color: Date2Colors.border),
                          ListTile(
                            onTap: _showBlockedModal,
                            title: Text('Blocked accounts', style: Date2Type.label()),
                            subtitle: Text(
                              'Review people you’ve blocked (${_blocked.length})',
                              style: Date2Type.small(),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Text('Get support', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    Container(
                      decoration: BoxDecoration(
                        color: Date2Colors.surface,
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                        border: Border.all(color: Date2Colors.border),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Dating safety tips'),
                                  content: const Text(
                                    '• Meet in a public place for your first date.\n'
                                    '• Tell a friend where you’re going.\n'
                                    '• Keep conversations on Date² until you feel comfortable.',
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Got it')),
                                  ],
                                ),
                              );
                            },
                            title: Text('Dating safety tips', style: Date2Type.label()),
                            subtitle: Text('Plan a safer first meeting', style: Date2Type.small()),
                            trailing: const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
                          ),
                          const Divider(height: 1, color: Date2Colors.border),
                          ListTile(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Safety team contact: safety@date2.app')),
                              );
                            },
                            title: Text('Contact support', style: Date2Type.label()),
                            subtitle: Text('Get help with a safety concern', style: Date2Type.small()),
                            trailing: const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Back to settings',
                      variant: Date2ButtonVariant.secondary,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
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
