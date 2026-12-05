import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import 'chat_thread_screen.dart';
import 'icebreaker_games_screen.dart';

class ChatListScreen extends StatefulWidget {
  final AppState appState;

  const ChatListScreen({super.key, required this.appState});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _searchCtrl = TextEditingController();
  List<ConversationSummary> _newMatches = [];
  List<ConversationSummary> _conversations = [];
  int _totalUnread = 0;
  bool _loading = true;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  @override
  void initState() {
    super.initState();
    _load();
    _wsSub = widget.appState.wsEvents.listen((event) {
      final type = event['type'] as String?;
      if (type == 'message:new' || type == 'match:new') {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.appState.currentUser?.id == 'preview-user') {
      if (!mounted) return;
      const maya = Date2User(
        id: 'user-maya',
        firstName: 'Maya',
        age: 27,
        city: 'Brooklyn, NY',
        interests: ['Film photography', 'Good coffee'],
        photos: ['https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=800&q=80'],
      );
      const jordan = Date2User(
        id: 'user-jordan',
        firstName: 'Jordan',
        age: 28,
        city: 'Brooklyn, NY',
        interests: ['Live music'],
        photos: ['https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=800&q=80'],
      );
      const samira = Date2User(
        id: 'user-samira',
        firstName: 'Samira',
        age: 26,
        city: 'Manhattan, NY',
        interests: ['Good food'],
        photos: ['https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80'],
      );
      const nico = Date2User(
        id: 'user-nico',
        firstName: 'Nico',
        age: 29,
        city: 'Queens, NY',
        interests: ['The outdoors'],
        photos: ['https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=800&q=80'],
      );
      setState(() {
        _newMatches = [
          const ConversationSummary(matchId: 'preview-maya', user: maya),
          const ConversationSummary(matchId: 'preview-jordan', user: jordan),
        ];
        _conversations = [
          const ConversationSummary(
            matchId: 'preview-maya',
            user: maya,
            unreadCount: 2,
            lastMessage: ChatMessage(
              id: 'p1',
              matchId: 'preview-maya',
              senderId: 'user-maya',
              content: 'That little cinema on the corner?',
              createdAt: '2026-12-04',
            ),
          ),
          const ConversationSummary(
            matchId: 'preview-jordan',
            user: jordan,
            lastMessage: ChatMessage(
              id: 'p2',
              matchId: 'preview-jordan',
              senderId: 'user-jordan',
              content: 'I’m making you a playlist.',
              createdAt: '2026-12-04',
            ),
          ),
          const ConversationSummary(
            matchId: 'preview-samira',
            user: samira,
            unreadCount: 1,
            lastMessage: ChatMessage(
              id: 'p3',
              matchId: 'preview-samira',
              senderId: 'user-samira',
              content: 'Sunday at the market sounds perfect.',
              createdAt: '2026-12-04',
            ),
          ),
          const ConversationSummary(
            matchId: 'preview-nico',
            user: nico,
            lastMessage: ChatMessage(
              id: 'p4',
              matchId: 'preview-nico',
              senderId: 'preview-user',
              content: 'There’s a trail I think you’d love.',
              createdAt: '2026-12-03',
            ),
          ),
        ];
        _totalUnread = 2;
        _loading = false;
      });
      return;
    }
    try {
      final res = await widget.appState.api.get('/api/chats');
      if (!mounted) return;
      setState(() {
        _newMatches = (res['newMatches'] as List)
            .map((e) => ConversationSummary.fromJson(e as Map<String, dynamic>))
            .toList();
        _conversations = (res['conversations'] as List)
            .map((e) => ConversationSummary.fromJson(e as Map<String, dynamic>))
            .toList();
        _totalUnread = (res['totalUnread'] ?? 0) as int;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openThread(String matchId, Date2User user) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatThreadScreen(
          appState: widget.appState,
          matchId: matchId,
          otherUser: user,
        ),
      ),
    );
    _load();
    widget.appState.refreshChatCounts();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _conversations
        : _conversations.where((c) {
            return c.user.firstName.toLowerCase().contains(query) ||
                (c.lastMessage?.content.toLowerCase().contains(query) ?? false);
          }).toList();

    return SafeArea(
      child: Column(
        children: [
          Date2TopBar(
            leading: Date2IconButton(
              icon: Icons.sports_esports_outlined,
              onTap: () {
                final target = _conversations.isNotEmpty
                    ? _conversations.first
                    : (_newMatches.isNotEmpty ? _newMatches.first : null);
                if (target != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => IcebreakerGamesScreen(
                        appState: widget.appState,
                        matchId: target.matchId,
                        otherUser: target.user,
                      ),
                    ),
                  );
                }
              },
            ),
            trailing: _totalUnread > 0
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Date2Colors.action,
                      borderRadius: BorderRadius.circular(Date2Radius.pill),
                    ),
                    child: Text(
                      '$_totalUnread unread chats',
                      style: Date2Type.eyebrow(Date2Colors.ink),
                    ),
                  )
                : null,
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
                    Text('KEEP IN TOUCH', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Chat', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Pick up where you left off.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    if (_newMatches.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('New matches', style: Date2Type.label()),
                          Text('${_newMatches.length} new', style: Date2Type.small()),
                        ],
                      ),
                      const SizedBox(height: Date2Spacing.s12),
                      SizedBox(
                        height: 86,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _newMatches.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 14),
                          itemBuilder: (_, i) {
                            final m = _newMatches[i];
                            return GestureDetector(
                              onTap: () => _openThread(m.matchId, m.user),
                              child: Column(
                                children: [
                                  Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Date2Colors.action, width: 2.5),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Date2NetworkImage(
                                      url: m.user.primaryPhoto,
                                      baseUrl: widget.appState.api.baseUrl,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(m.user.firstName, style: Date2Type.small(Date2Colors.ink)),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: Date2Spacing.s16),
                    ],
                    Text('Messages', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: Date2Type.body(),
                      decoration: InputDecoration(
                        hintText: 'Search messages',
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
                    const SizedBox(height: Date2Spacing.s16),
                    if (_loading)
                      const Date2SkeletonBox(height: 200)
                    else if (filtered.isEmpty)
                      const Date2EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'No conversations yet',
                        subtitle: 'Like profiles in Home or Explore to start chatting.',
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: Date2Colors.border),
                        itemBuilder: (_, i) {
                          final c = filtered[i];
                          final isMine = c.lastMessage?.senderId == widget.appState.currentUser?.id;
                          final preview = c.lastMessage == null
                              ? 'Say hello!'
                              : '${isMine ? 'You: ' : ''}${c.lastMessage!.content}';
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(vertical: 6),
                            onTap: () => _openThread(c.matchId, c.user),
                            leading: ClipOval(
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: Date2NetworkImage(
                                  url: c.user.primaryPhoto,
                                  baseUrl: widget.appState.api.baseUrl,
                                ),
                              ),
                            ),
                            title: Row(
                              children: [
                                Text(c.user.firstName, style: Date2Type.label()),
                                if (c.vanishMode) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Date2Colors.ink,
                                      borderRadius: BorderRadius.circular(Date2Radius.pill),
                                    ),
                                    child: Text(
                                      'VANISH',
                                      style: Date2Type.eyebrow(Date2Colors.action).copyWith(fontSize: 9),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              preview,
                              style: Date2Type.small(
                                c.unreadCount > 0 ? Date2Colors.ink : Date2Colors.muted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: c.unreadCount > 0
                                ? Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: const BoxDecoration(
                                      color: Date2Colors.action,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '${c.unreadCount}',
                                      style: Date2Type.eyebrow(Date2Colors.ink),
                                    ),
                                  )
                                : const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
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
