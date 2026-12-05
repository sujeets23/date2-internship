import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class SubscriptionScreen extends StatefulWidget {
  final AppState appState;
  final bool isPaywall;
  final VoidCallback? onSkip;

  const SubscriptionScreen({
    super.key,
    required this.appState,
    this.isPaywall = false,
    this.onSkip,
  });

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  String _selectedPlanId = 'plan_50';
  bool _loading = true;
  bool _submitting = false;
  bool _gatewayConfigured = false;
  String? _error;
  List<Map<String, dynamic>> _plans = const [
    {
      'id': 'plan_50',
      'name': 'Starter',
      'priceInr': 50,
      'billingLabel': '₹50 / month',
      'badge': 'STARTER',
      'description': 'Essential access to Date² — no free tier.',
    },
    {
      'id': 'plan_100',
      'name': 'Plus',
      'priceInr': 100,
      'billingLabel': '₹100 / month',
      'badge': 'POPULAR',
      'description': 'Priority in Explore, Likes You & AI Wingman.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    try {
      final res = await widget.appState.api.get('/api/subscription/plans');
      if (!mounted) return;
      setState(() {
        _plans = List<Map<String, dynamic>>.from(res['plans'] ?? _plans);
        _gatewayConfigured = res['gatewayConfigured'] == true;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startCheckout() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final order = await widget.appState.api.post('/api/subscription/checkout', {
        'planId': _selectedPlanId,
      });
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Razorpay Order Created'),
          content: Text(
            'Order ${order['orderId']} for ₹${(order['amountPaise'] as int) ~/ 100} INR is ready. Complete payment with the Razorpay Checkout SDK.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          ],
        ),
      );
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not reach payment server.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    final selectedPlan = _plans.firstWhere(
      (p) => p['id'] == _selectedPlanId,
      orElse: () => _plans.first,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: widget.isPaywall
                  ? null
                  : Date2IconButton(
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
                    Text('MEMBERSHIP', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Choose your plan', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'No free plan — choose ₹50/mo or ₹100/mo for real, intentional connections.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    if (user != null && user.hasActiveSubscription)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: Date2Spacing.s16),
                        padding: const EdgeInsets.all(Date2Spacing.s16),
                        decoration: BoxDecoration(
                          color: Date2Colors.limeSoft,
                          borderRadius: BorderRadius.circular(Date2Radius.r16),
                          border: Border.all(color: Date2Colors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_rounded, color: Date2Colors.ink),
                            const SizedBox(width: Date2Spacing.s12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Active membership', style: Date2Type.label()),
                                  Text(
                                    'Plan: ${user.subscriptionPlan == 'plan_50' ? '₹50 / month' : user.subscriptionPlan == 'plan_100' ? '₹100 / month' : user.subscriptionPlan}',
                                    style: Date2Type.small(Date2Colors.muted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s12),
                        margin: const EdgeInsets.only(bottom: Date2Spacing.s16),
                        decoration: BoxDecoration(
                          color: Date2Colors.dangerSoft,
                          borderRadius: BorderRadius.circular(Date2Radius.r12),
                        ),
                        child: Text(_error!, style: Date2Type.small(Date2Colors.danger)),
                      ),
                    ],
                    if (_loading)
                      const Date2SkeletonBox(height: 240)
                    else
                      for (final plan in _plans)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Date2Spacing.s12),
                          child: _PlanCard(
                            plan: plan,
                            selected: _selectedPlanId == plan['id'],
                            onTap: () => setState(() => _selectedPlanId = plan['id'] as String),
                          ),
                        ),
                    const SizedBox(height: Date2Spacing.s8),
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
                          Text('INCLUDED IN EVERY PLAN', style: Date2Type.eyebrow()),
                          const SizedBox(height: Date2Spacing.s8),
                          const _PerkRow('Unlimited Daily Edit & Explore discovery'),
                          const _PerkRow('Real-time chat, Vanish Mode & Icebreaker games'),
                          const _PerkRow('AI Wingman & AI Date Planner'),
                          const _PerkRow('Mutual-consent live video calling'),
                        ],
                      ),
                    ),
                    if (!_gatewayConfigured) ...[
                      const SizedBox(height: Date2Spacing.s12),
                      Text(
                        'Note: Razorpay credentials (RAZORPAY_KEY_ID / RAZORPAY_KEY_SECRET) are not configured on the backend server yet.',
                        style: Date2Type.small(Date2Colors.muted),
                      ),
                    ],
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Continue with ₹${selectedPlan['priceInr']}',
                      loading: _submitting,
                      onPressed: _startCheckout,
                    ),
                    if (widget.isPaywall) ...[
                      if (widget.onSkip != null) ...[
                        const SizedBox(height: Date2Spacing.s12),
                        Date2Button(
                          label: 'Skip for now',
                          variant: Date2ButtonVariant.secondary,
                          onPressed: widget.onSkip,
                        ),
                      ],
                      const SizedBox(height: Date2Spacing.s12),
                      Date2Button(
                        label: 'Log out',
                        variant: Date2ButtonVariant.secondary,
                        onPressed: () => widget.appState.logout(),
                      ),
                    ],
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

class _PlanCard extends StatelessWidget {
  final Map<String, dynamic> plan;
  final bool selected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Date2Colors.limeSoft : Date2Colors.canvas,
      borderRadius: BorderRadius.circular(Date2Radius.r20),
      child: InkWell(
        borderRadius: BorderRadius.circular(Date2Radius.r20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(Date2Spacing.s16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Date2Radius.r20),
            border: Border.all(
              color: selected ? Date2Colors.ink : Date2Colors.border,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(plan['name'] as String, style: Date2Type.heading()),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: selected ? Date2Colors.action : Date2Colors.surface,
                            borderRadius: BorderRadius.circular(Date2Radius.pill),
                          ),
                          child: Text(
                            (plan['badge'] ?? '') as String,
                            style: Date2Type.eyebrow(Date2Colors.ink),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(plan['description'] as String, style: Date2Type.small(Date2Colors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '₹${plan['priceInr']}',
                style: Date2Type.title(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  final String text;
  const _PerkRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, size: 18, color: Date2Colors.ink),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Date2Type.small(Date2Colors.ink))),
        ],
      ),
    );
  }
}
