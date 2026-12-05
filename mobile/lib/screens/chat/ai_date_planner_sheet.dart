import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class AiDatePlannerSheet extends StatefulWidget {
  final AppState appState;
  final String matchId;
  final Date2User otherUser;
  final ValueChanged<String> onSendPlan;

  const AiDatePlannerSheet({
    super.key,
    required this.appState,
    required this.matchId,
    required this.otherUser,
    required this.onSendPlan,
  });

  @override
  State<AiDatePlannerSheet> createState() => _AiDatePlannerSheetState();
}

class _AiDatePlannerSheetState extends State<AiDatePlannerSheet> {
  String _vibe = 'Casual & creative';
  String _budget = '₹500 – ₹1,500';
  final _neighborhoodCtrl = TextEditingController(text: 'Brooklyn, NY');
  final _dateTimeCtrl = TextEditingController(text: 'Saturday, 6:00 PM');
  final _dietaryCtrl = TextEditingController(text: 'No restrictions');

  bool _loading = false;
  Map<String, dynamic>? _plan;
  String? _error;

  static const _vibes = ['Casual & creative', 'Coffee & walk', 'Foodie evening', 'Outdoorsy'];
  static const _budgets = ['Under ₹500', '₹500 – ₹1,500', '₹1,500 – ₹3,000', 'Splurge'];

  @override
  void initState() {
    super.initState();
    _neighborhoodCtrl.text = widget.otherUser.city.isNotEmpty ? widget.otherUser.city : 'Brooklyn, NY';
  }

  @override
  void dispose() {
    _neighborhoodCtrl.dispose();
    _dateTimeCtrl.dispose();
    _dietaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
      _plan = null;
    });
    try {
      final res = await widget.appState.api.post(
        '/api/chats/${widget.matchId}/ai/date-planner',
        {
          'vibe': _vibe,
          'budget': _budget,
          'neighborhood': _neighborhoodCtrl.text.trim(),
          'preferredDateTime': _dateTimeCtrl.text.trim(),
          'dietaryPreferences': _dietaryCtrl.text.trim(),
        },
      );
      setState(() => _plan = res['plan'] as Map<String, dynamic>?);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Date2Spacing.s24,
          Date2Spacing.s24,
          Date2Spacing.s24,
          MediaQuery.of(context).viewInsets.bottom + Date2Spacing.s24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('AI DATE PLANNER', style: Date2Type.eyebrow()),
              const SizedBox(height: 4),
              Text('Plan a date with ${widget.otherUser.firstName}', style: Date2Type.heading()),
              const SizedBox(height: 12),
              Text('Vibe', style: Date2Type.label()),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _vibes
                    .map((v) => Date2Chip(
                          label: v,
                          selected: _vibe == v,
                          onTap: () => setState(() => _vibe = v),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              Text('Budget', style: Date2Type.label()),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _budgets
                    .map((b) => Date2Chip(
                          label: b,
                          selected: _budget == b,
                          onTap: () => setState(() => _budget = b),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              Date2TextField(label: 'Neighborhood', hint: 'Brooklyn, NY', controller: _neighborhoodCtrl),
              const SizedBox(height: 10),
              Date2TextField(label: 'Preferred date & time', hint: 'Saturday, 6:00 PM', controller: _dateTimeCtrl),
              const SizedBox(height: 10),
              Date2TextField(label: 'Dietary preferences', hint: 'Vegetarian, vegan, etc.', controller: _dietaryCtrl),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Date2Spacing.s12),
                  decoration: BoxDecoration(
                    color: Date2Colors.dangerSoft,
                    borderRadius: BorderRadius.circular(Date2Radius.r12),
                  ),
                  child: Text(_error!, style: Date2Type.small(Date2Colors.danger)),
                ),
                const SizedBox(height: 12),
              ],
              if (_plan != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Date2Spacing.s16),
                  decoration: BoxDecoration(
                    color: Date2Colors.limeSoft,
                    borderRadius: BorderRadius.circular(Date2Radius.r16),
                    border: Border.all(color: Date2Colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((_plan!['title'] ?? 'Date Idea') as String, style: Date2Type.label()),
                      const SizedBox(height: 4),
                      Text((_plan!['summary'] ?? '') as String, style: Date2Type.small(Date2Colors.ink)),
                      if (_plan!['estimatedBudget'] != null) ...[
                        const SizedBox(height: 4),
                        Text('Est. budget: ${_plan!['estimatedBudget']}', style: Date2Type.eyebrow(Date2Colors.ink)),
                      ],
                      const SizedBox(height: 8),
                      for (final stop in (_plan!['stops'] as List? ?? const []))
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '• ${stop['time']} — ${stop['place']} (${stop['estimatedCost'] ?? ''}): ${stop['activity']}',
                            style: Date2Type.small(Date2Colors.muted),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Date2Button(
                  label: 'Share itinerary in chat',
                  onPressed: () {
                    widget.onSendPlan(
                      'Proposed Date (${_dateTimeCtrl.text.trim()} · $_budget): ${_plan!['title']} — ${_plan!['summary']}',
                    );
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 8),
              ],
              Date2Button(
                label: _plan == null ? 'Generate date plan' : 'Regenerate',
                variant: _plan == null ? Date2ButtonVariant.primary : Date2ButtonVariant.secondary,
                loading: _loading,
                onPressed: _generate,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
