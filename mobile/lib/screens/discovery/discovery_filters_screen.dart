import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class DiscoveryFiltersScreen extends StatefulWidget {
  final AppState appState;

  const DiscoveryFiltersScreen({super.key, required this.appState});

  @override
  State<DiscoveryFiltersScreen> createState() => _DiscoveryFiltersScreenState();
}

class _DiscoveryFiltersScreenState extends State<DiscoveryFiltersScreen> {
  late RangeValues _ageRange;
  late double _distance;
  late Set<String> _interests;
  bool _saving = false;

  static const _allInterests = [
    'Film photos',
    'Food markets',
    'Hiking',
    'Live music',
    'Good coffee',
    'Museums',
    'Indie films',
    'Cooking',
    'Books',
  ];

  @override
  void initState() {
    super.initState();
    final u = widget.appState.currentUser;
    _ageRange = RangeValues(
      (u?.filterMinAge ?? 25).toDouble().clamp(18, 60),
      (u?.filterMaxAge ?? 35).toDouble().clamp(18, 60),
    );
    _distance = (u?.filterMaxDistance ?? 15).toDouble().clamp(1, 50);
    _interests = Set<String>.from(u?.filterInterests ?? const []);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final res = await widget.appState.api.put('/api/profile/filters', {
        'minAge': _ageRange.start.round(),
        'maxAge': _ageRange.end.round(),
        'maxDistance': _distance.round(),
        'interests': _interests.toList(),
      });
      final user = Date2User.fromJson(res['user'] as Map<String, dynamic>);
      widget.appState.updateUser(user);
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _reset() {
    setState(() {
      _ageRange = const RangeValues(21, 38);
      _distance = 25;
      _interests.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final city = widget.appState.currentUser?.city ?? 'Brooklyn, NY';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              trailing: Date2IconButton(
                icon: Icons.close_rounded,
                onTap: () => Navigator.pop(context, false),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DISCOVER', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Discovery filters', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Make Explore feel a little more like you.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Age range', style: Date2Type.label()),
                        Text(
                          '${_ageRange.start.round()} – ${_ageRange.end.round()}${_ageRange.end.round() >= 60 ? '+' : ''}',
                          style: Date2Type.label(),
                        ),
                      ],
                    ),
                    RangeSlider(
                      values: _ageRange,
                      min: 18,
                      max: 60,
                      activeColor: Date2Colors.ink,
                      inactiveColor: Date2Colors.border,
                      onChanged: (v) => setState(() => _ageRange = v),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('18', style: Date2Type.small()),
                        Text('60+', style: Date2Type.small()),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Distance', style: Date2Type.label()),
                        Text('${_distance.round()} miles', style: Date2Type.label()),
                      ],
                    ),
                    Slider(
                      value: _distance,
                      min: 1,
                      max: 50,
                      activeColor: Date2Colors.ink,
                      inactiveColor: Date2Colors.border,
                      onChanged: (v) => setState(() => _distance = v),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('1 mile', style: Date2Type.small()),
                        Text('50 miles', style: Date2Type.small()),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Text('Interests', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _allInterests.map((tag) {
                        final selected = _interests.contains(tag);
                        return Date2Chip(
                          label: tag,
                          selected: selected,
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _interests.remove(tag);
                              } else {
                                _interests.add(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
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
                          Text('Searching near $city', style: Date2Type.label()),
                          const SizedBox(height: 4),
                          Text(
                            'Distance is measured from your current location.',
                            style: Date2Type.small(Date2Colors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                  ],
                ),
              ),
            ),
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
                      label: 'Reset',
                      variant: Date2ButtonVariant.secondary,
                      onPressed: _reset,
                    ),
                  ),
                  const SizedBox(width: Date2Spacing.s12),
                  Expanded(
                    child: Date2Button(
                      label: 'Show people',
                      loading: _saving,
                      onPressed: _save,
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
}
