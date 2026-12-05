import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class ReportProfileScreen extends StatefulWidget {
  final AppState appState;
  final Date2User targetUser;

  const ReportProfileScreen({
    super.key,
    required this.appState,
    required this.targetUser,
  });

  @override
  State<ReportProfileScreen> createState() => _ReportProfileScreenState();
}

class _ReportProfileScreenState extends State<ReportProfileScreen> {
  String _reason = 'Harassment or abuse';
  final _detailsCtrl = TextEditingController();
  bool _submitting = false;

  static const _reasons = [
    'Harassment or abuse',
    'Fake profile or scam',
    'Inappropriate content',
    'Something else',
  ];

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await widget.appState.api.post('/api/safety/report', {
        'targetUserId': widget.targetUser.id,
        'reason': _reason,
        'details': _detailsCtrl.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted. Thank you for helping keep Date² safe.')),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              trailing: Date2IconButton(
                icon: Icons.close_rounded,
                onTap: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SAFETY', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Report profile', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Tell us what happened. The person won’t see who reported them.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Container(
                      padding: const EdgeInsets.all(Date2Spacing.s12),
                      decoration: BoxDecoration(
                        color: Date2Colors.surface,
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                        border: Border.all(color: Date2Colors.border),
                      ),
                      child: Row(
                        children: [
                          ClipOval(
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Date2NetworkImage(
                                url: widget.targetUser.primaryPhoto,
                                baseUrl: widget.appState.api.baseUrl,
                              ),
                            ),
                          ),
                          const SizedBox(width: Date2Spacing.s12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.targetUser.firstName}, ${widget.targetUser.age ?? ''}',
                                style: Date2Type.label(),
                              ),
                              Text('Reporting this profile', style: Date2Type.small()),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Text('What’s the reason?', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    for (final r in _reasons)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: _reason == r ? Date2Colors.limeSoft : Date2Colors.surface,
                          borderRadius: BorderRadius.circular(Date2Radius.r12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(Date2Radius.r12),
                            onTap: () => setState(() => _reason = r),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(Date2Radius.r12),
                                border: Border.all(
                                  color: _reason == r ? Date2Colors.ink : Date2Colors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _reason == r
                                        ? Icons.radio_button_checked_rounded
                                        : Icons.radio_button_off_rounded,
                                    size: 20,
                                    color: Date2Colors.ink,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(r, style: Date2Type.body()),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(
                      label: 'Anything else? (optional)',
                      hint: 'Add details',
                      controller: _detailsCtrl,
                      maxLines: 3,
                    ),
                    const SizedBox(height: Date2Spacing.s12),
                    Text(
                      'If someone is in immediate danger, contact local emergency services.',
                      style: Date2Type.small(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Submit report',
                      variant: Date2ButtonVariant.destructive,
                      loading: _submitting,
                      onPressed: _submit,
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
