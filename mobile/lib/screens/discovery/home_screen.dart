import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../profile/notifications_screen.dart';
import 'match_modal_screen.dart';
import 'profile_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState appState;
  final void Function(String matchId, Date2User user) onOpenChat;

  const HomeScreen({
    super.key,
    required this.appState,
    required this.onOpenChat,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Date2User? _pick;
  bool _loading = true;
  String? _error;
  double _dragX = 0;

  @override
  void initState() {
    super.initState();
    _loadPick();
  }

  Future<void> _loadPick() async {
    setState(() {
      _loading = true;
      _error = null;
      _dragX = 0;
    });
    if (widget.appState.currentUser?.id == 'preview-user') {
      if (mounted) {
        setState(() {
          _pick = const Date2User(
            id: 'user-maya',
            firstName: 'Maya',
            age: 27,
            city: 'Brooklyn, NY',
            pronouns: 'She/Her',
            promptQuestion: 'A perfect Sunday',
            promptAnswer: 'A long walk with my film camera, then a matinee at the little cinema.',
            interests: ['Film photos', 'Good coffee', 'Indie films'],
            photos: [
              'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=800&q=80',
            ],
            kycStatus: 'verified',
            distanceMiles: 2,
          );
          _loading = false;
        });
      }
      return;
    }
    try {
      final res = await widget.appState.api.get('/api/discovery/daily-pick');
      final pickJson = res['pick'] as Map<String, dynamic>?;
      if (mounted) {
        setState(() {
          _pick = pickJson != null ? Date2User.fromJson(pickJson) : null;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not load your daily edit.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _swipe(String action) async {
    final target = _pick;
    if (target == null) return;
    HapticFeedback.mediumImpact();

    if (widget.appState.currentUser?.id == 'preview-user') {
      if (action == 'like' && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => MatchModalScreen(
              appState: widget.appState,
              matchedUser: target,
              onMessage: () {
                Navigator.pop(context);
                widget.onOpenChat('preview-match-maya', target);
              },
              onKeepExploring: () => Navigator.pop(context),
            ),
          ),
        );
      }
      _loadPick();
      return;
    }

    try {
      final res = await widget.appState.api.post('/api/discovery/swipe', {
        'targetUserId': target.id,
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
      _loadPick();
    } catch (_) {
      _loadPick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    final unreadNotifs = widget.appState.unreadNotifications;

    return SafeArea(
      child: Column(
        children: [
          Date2TopBar(
            leading: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Date2Colors.surface,
                borderRadius: BorderRadius.circular(Date2Radius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: Date2Colors.ink),
                  const SizedBox(width: 4),
                  Text(
                    user?.city ?? 'Brooklyn, NY',
                    style: Date2Type.small(Date2Colors.ink).copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            trailing: Stack(
              clipBehavior: Clip.none,
              children: [
                Date2IconButton(
                  icon: Icons.notifications_none_rounded,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => NotificationsScreen(appState: widget.appState),
                      ),
                    );
                    setState(() {});
                  },
                ),
                if (unreadNotifs > 0)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Date2Colors.danger,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadPick,
              color: Date2Colors.ink,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOUR DAILY EDIT', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Good to see you,\n${user?.firstName ?? 'Alex'}.',
                      style: Date2Type.title(),
                    ),
                    const SizedBox(height: Date2Spacing.s8),
                    Text(
                      'A fresh face, a good question, a real connection.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    if (_loading)
                      const Date2SkeletonBox(height: 420, radius: Date2Radius.r24)
                    else if (_error != null)
                      Date2EmptyState(
                        icon: Icons.wifi_off_rounded,
                        title: 'Connection hiccup',
                        subtitle: _error!,
                        actionLabel: 'Try again',
                        onAction: _loadPick,
                      )
                    else if (_pick == null)
                      Date2EmptyState(
                        icon: Icons.auto_awesome_outlined,
                        title: 'You’re all caught up',
                        subtitle: 'Check Explore to discover more people near ${user?.city ?? 'you'}.',
                        actionLabel: 'Refresh',
                        onAction: _loadPick,
                      )
                    else
                      _buildSwipeCard(_pick!),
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

  Widget _buildSwipeCard(Date2User pick) {
    final angle = (_dragX / 400).clamp(-0.12, 0.12);

    return Column(
      children: [
        GestureDetector(
          onHorizontalDragUpdate: (details) {
            setState(() => _dragX += details.delta.dx);
          },
          onHorizontalDragEnd: (_) {
            if (_dragX > 100) {
              _swipe('like');
            } else if (_dragX < -100) {
              _swipe('pass');
            } else {
              setState(() => _dragX = 0);
            }
          },
          onTap: () async {
            final action = await Navigator.of(context).push<String>(
              MaterialPageRoute(
                builder: (_) => ProfileDetailScreen(
                  appState: widget.appState,
                  profile: pick,
                ),
              ),
            );
            if (action == 'like' || action == 'pass') {
              _swipe(action!);
            }
          },
          child: Transform.translate(
            offset: Offset(_dragX, 0),
            child: Transform.rotate(
              angle: angle,
              child: Container(
                decoration: BoxDecoration(
                  color: Date2Colors.canvas,
                  borderRadius: BorderRadius.circular(Date2Radius.r24),
                  border: Border.all(color: Date2Colors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Date2Colors.ink.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 360,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Date2NetworkImage(
                            url: pick.primaryPhoto,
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
                                    Date2Colors.ink.withValues(alpha: 0.72),
                                  ],
                                  stops: const [0.5, 1.0],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 14,
                            left: 14,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Date2Colors.action,
                                borderRadius: BorderRadius.circular(Date2Radius.pill),
                              ),
                              child: Text(
                                '✦ TODAY’S PICK',
                                style: Date2Type.eyebrow(Date2Colors.ink),
                              ),
                            ),
                          ),
                          if (_dragX.abs() > 25)
                            Positioned(
                              top: 14,
                              right: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _dragX > 0 ? Date2Colors.action : Date2Colors.dangerSoft,
                                  borderRadius: BorderRadius.circular(Date2Radius.pill),
                                ),
                                child: Text(
                                  _dragX > 0 ? 'LIKE' : 'PASS',
                                  style: Date2Type.label(
                                    _dragX > 0 ? Date2Colors.ink : Date2Colors.danger,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '${pick.firstName}, ${pick.age ?? 27}',
                                      style: Date2Type.heading(Date2Colors.canvas),
                                    ),
                                    if (pick.kycStatus == 'verified') ...[
                                      const SizedBox(width: 6),
                                      const Icon(Icons.verified_rounded,
                                          size: 18, color: Date2Colors.action),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${pick.distanceMiles} miles away · ${pick.interests.isNotEmpty ? pick.interests.first : pick.city}',
                                  style: Date2Type.small(Date2Colors.canvas.withValues(alpha: 0.9)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('THE ICEBREAKER', style: Date2Type.eyebrow()),
                          const SizedBox(height: 4),
                          Text(
                            pick.promptQuestion == 'A perfect Sunday'
                                ? 'What’s your ideal slow Sunday?'
                                : pick.promptQuestion,
                            style: Date2Type.label(),
                          ),
                          if (pick.promptAnswer.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              pick.promptAnswer,
                              style: Date2Type.small(Date2Colors.muted),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: Date2Spacing.s16),
                          Row(
                            children: [
                              Expanded(
                                child: Date2Button(
                                  label: 'Pass',
                                  variant: Date2ButtonVariant.secondary,
                                  height: 44,
                                  onPressed: () => _swipe('pass'),
                                ),
                              ),
                              const SizedBox(width: Date2Spacing.s12),
                              Expanded(
                                child: Date2Button(
                                  label: 'Like ${pick.firstName}',
                                  height: 44,
                                  onPressed: () => _swipe('like'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
