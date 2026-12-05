import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class NotificationsScreen extends StatefulWidget {
  final AppState appState;

  const NotificationsScreen({super.key, required this.appState});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.appState.api.get('/api/safety/notifications');
      final list = (res['notifications'] as List)
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
      await widget.appState.api.post('/api/safety/notifications/read-all');
      await widget.appState.refreshUser();
      if (mounted) {
        setState(() {
          _items = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('UPDATES', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Notifications', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s16),
                    Expanded(
                      child: _loading
                          ? const Date2SkeletonBox(height: 200)
                          : _items.isEmpty
                              ? const Date2EmptyState(
                                  icon: Icons.notifications_none_rounded,
                                  title: 'No notifications yet',
                                  subtitle: 'New matches, likes, and messages will appear here.',
                                )
                              : ListView.separated(
                                  itemCount: _items.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (_, i) {
                                    final n = _items[i];
                                    return Container(
                                      padding: const EdgeInsets.all(Date2Spacing.s16),
                                      decoration: BoxDecoration(
                                        color: n.isRead ? Date2Colors.surface : Date2Colors.limeSoft,
                                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                                        border: Border.all(color: Date2Colors.border),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            n.type == 'match'
                                                ? Icons.favorite_rounded
                                                : n.type == 'like'
                                                    ? Icons.auto_awesome_rounded
                                                    : Icons.chat_bubble_outline_rounded,
                                            color: Date2Colors.ink,
                                          ),
                                          const SizedBox(width: Date2Spacing.s12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(n.title, style: Date2Type.label()),
                                                const SizedBox(height: 2),
                                                Text(n.body, style: Date2Type.small(Date2Colors.muted)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                    ),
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
