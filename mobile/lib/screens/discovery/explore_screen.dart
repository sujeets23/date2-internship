import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import 'discovery_filters_screen.dart';
import 'likes_you_screen.dart';
import 'match_modal_screen.dart';
import 'profile_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  final AppState appState;
  final void Function(String matchId, Date2User user) onOpenChat;

  const ExploreScreen({
    super.key,
    required this.appState,
    required this.onOpenChat,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  String _category = 'for_you';
  List<Date2User> _profiles = [];
  bool _loading = true;

  static const _categories = [
    ('for_you', 'For you'),
    ('nearby', 'Nearby'),
    ('creative', 'Creative'),
    ('outdoors', 'Outdoors'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final q = Uri.encodeComponent(_searchCtrl.text.trim());
      final res = await widget.appState.api.get('/api/discovery/explore?category=$_category&q=$q');
      final list = (res['profiles'] as List)
          .map((e) => Date2User.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) {
        setState(() {
          _profiles = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleProfileTap(Date2User profile) async {
    final action = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ProfileDetailScreen(appState: widget.appState, profile: profile),
      ),
    );
    if (action == 'like' || action == 'pass') {
      final res = await widget.appState.api.post('/api/discovery/swipe', {
        'targetUserId': profile.id,
        'action': action,
      });
      if (!mounted) return;
      if (res['matched'] == true) {
        final matchId = res['matchId'] as String;
        final matchedUser = Date2User.fromJson(res['matchedUser'] as Map<String, dynamic>);
        await Navigator.of(context).push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => MatchModalScreen(
              appState: widget.appState,
              matchedUser: matchedUser,
              onMessage: () {
                Navigator.pop(context);
                widget.onOpenChat(matchId, matchedUser);
              },
              onKeepExploring: () => Navigator.pop(context),
            ),
          ),
        );
      }
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Date2TopBar(
            leading: Date2IconButton(
              icon: Icons.favorite_border_rounded,
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LikesYouScreen(
                      appState: widget.appState,
                      onOpenChat: widget.onOpenChat,
                    ),
                  ),
                );
                _load();
              },
            ),
            trailing: Date2IconButton(
              icon: Icons.tune_rounded,
              onTap: () async {
                final updated = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => DiscoveryFiltersScreen(appState: widget.appState),
                  ),
                );
                if (updated == true) _load();
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              color: Date2Colors.ink,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DISCOVER', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Explore', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Meet people who share your interests.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _load(),
                      onChanged: (_) => _load(),
                      style: Date2Type.body(),
                      decoration: InputDecoration(
                        hintText: 'Search interests',
                        hintStyle: Date2Type.body(Date2Colors.muted),
                        prefixIcon: const Icon(Icons.search_rounded, color: Date2Colors.muted),
                        filled: true,
                        fillColor: Date2Colors.surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Date2Radius.pill),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _categories.map((c) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Date2Chip(
                              label: c.$2,
                              selected: _category == c.$1,
                              onTap: () {
                                setState(() => _category = c.$1);
                                _load();
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    if (_loading)
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.72,
                        children: List.generate(4, (_) => const Date2SkeletonBox(height: 220)),
                      )
                    else if (_profiles.isEmpty)
                      Date2EmptyState(
                        icon: Icons.explore_off_outlined,
                        title: 'No matches for these filters',
                        subtitle: 'Try broadening your age range, distance, or interests.',
                        actionLabel: 'Adjust filters',
                        onAction: () async {
                          final updated = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => DiscoveryFiltersScreen(appState: widget.appState),
                            ),
                          );
                          if (updated == true) _load();
                        },
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _profiles.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (context, i) {
                          final p = _profiles[i];
                          return GestureDetector(
                            onTap: () => _handleProfileTap(p),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(Date2Radius.r20),
                                border: Border.all(color: Date2Colors.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Date2NetworkImage(
                                    url: p.primaryPhoto,
                                    baseUrl: widget.appState.api.baseUrl,
                                  ),
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Date2Colors.ink.withValues(alpha: 0.78),
                                          ],
                                          stops: const [0.55, 1.0],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 12,
                                    right: 12,
                                    bottom: 12,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${p.firstName}, ${p.age ?? 27}',
                                          style: Date2Type.label(Date2Colors.canvas),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          p.interests.isNotEmpty ? p.interests.first : p.city,
                                          style: Date2Type.small(Date2Colors.canvas.withValues(alpha: 0.85))
                                              .copyWith(fontSize: 12),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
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
          ),
        ],
      ),
    );
  }
}
