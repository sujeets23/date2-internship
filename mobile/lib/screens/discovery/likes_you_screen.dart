import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import 'match_modal_screen.dart';
import 'profile_detail_screen.dart';

class LikesYouScreen extends StatefulWidget {
  final AppState appState;
  final void Function(String matchId, Date2User user) onOpenChat;

  const LikesYouScreen({
    super.key,
    required this.appState,
    required this.onOpenChat,
  });

  @override
  State<LikesYouScreen> createState() => _LikesYouScreenState();
}

class _LikesYouScreenState extends State<LikesYouScreen> {
  int _tab = 0; // 0: Received, 1: Sent
  List<Date2User> _received = [];
  List<Date2User> _sent = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.appState.api.get('/api/discovery/likes');
      if (mounted) {
        setState(() {
          _received = (res['received'] as List)
              .map((e) => Date2User.fromJson(e as Map<String, dynamic>))
              .toList();
          _sent = (res['sent'] as List)
              .map((e) => Date2User.fromJson(e as Map<String, dynamic>))
              .toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openProfile(Date2User p) async {
    final action = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ProfileDetailScreen(appState: widget.appState, profile: p),
      ),
    );
    if (action == 'like' || action == 'pass') {
      final res = await widget.appState.api.post('/api/discovery/swipe', {
        'targetUserId': p.id,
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
    final list = _tab == 0 ? _received : _sent;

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
                    Text('DISCOVER', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Likes you', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Like someone back to make it a match.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Row(
                      children: [
                        Date2Chip(
                          label: 'Received (${_received.length})',
                          selected: _tab == 0,
                          onTap: () => setState(() => _tab = 0),
                        ),
                        const SizedBox(width: 8),
                        Date2Chip(
                          label: 'Sent (${_sent.length})',
                          selected: _tab == 1,
                          onTap: () => setState(() => _tab = 1),
                        ),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    if (_loading)
                      const Date2SkeletonBox(height: 240)
                    else if (list.isEmpty)
                      Date2EmptyState(
                        icon: Icons.favorite_outline_rounded,
                        title: _tab == 0 ? 'No incoming likes yet' : 'No sent likes yet',
                        subtitle: 'Keep exploring to connect with people nearby.',
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: list.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (context, i) {
                          final p = list[i];
                          return GestureDetector(
                            onTap: () => _openProfile(p),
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
          ],
        ),
      ),
    );
  }
}
