import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class IcebreakerGamesScreen extends StatefulWidget {
  final AppState appState;
  final String matchId;
  final Date2User otherUser;

  const IcebreakerGamesScreen({
    super.key,
    required this.appState,
    required this.matchId,
    required this.otherUser,
  });

  @override
  State<IcebreakerGamesScreen> createState() => _IcebreakerGamesScreenState();
}

class _IcebreakerGamesScreenState extends State<IcebreakerGamesScreen> {
  List<Map<String, dynamic>> _games = [];
  bool _loading = true;
  String? _selectedThisOrThat;

  final _stmt1Ctrl = TextEditingController();
  final _stmt2Ctrl = TextEditingController();
  final _stmt3Ctrl = TextEditingController();
  int _lieIndex = 2;

  @override
  void initState() {
    super.initState();
    _loadGames();
  }

  @override
  void dispose() {
    _stmt1Ctrl.dispose();
    _stmt2Ctrl.dispose();
    _stmt3Ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadGames() async {
    try {
      final res = await widget.appState.api.get('/api/chats/${widget.matchId}/games');
      if (mounted) {
        setState(() {
          _games = List<Map<String, dynamic>>.from(res['games'] ?? const []);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startThisOrThat(String pick) async {
    setState(() => _selectedThisOrThat = pick);
    await widget.appState.api.post('/api/chats/${widget.matchId}/games', {
      'gameType': 'this_or_that',
      'prompt': 'Sunrise coffee OR Late-night bites',
      'optionA': 'Sunrise coffee',
      'optionB': 'Late-night bites',
      'pick': pick,
    });
    _loadGames();
  }

  Future<void> _startTwoTruths() async {
    final s1 = _stmt1Ctrl.text.trim();
    final s2 = _stmt2Ctrl.text.trim();
    final s3 = _stmt3Ctrl.text.trim();
    if (s1.isEmpty || s2.isEmpty || s3.isEmpty) return;

    await widget.appState.api.post('/api/chats/${widget.matchId}/games', {
      'gameType': 'two_truths',
      'statements': [s1, s2, s3],
      'lieIndex': _lieIndex,
    });
    _stmt1Ctrl.clear();
    _stmt2Ctrl.clear();
    _stmt3Ctrl.clear();
    if (mounted) Navigator.pop(context);
    _loadGames();
  }

  void _openTwoTruthsComposer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Date2Colors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Two Truths & a Lie', style: Date2Type.heading()),
                const SizedBox(height: 12),
                Date2TextField(label: 'Statement 1', hint: 'I lived in Tokyo for a year', controller: _stmt1Ctrl),
                const SizedBox(height: 10),
                Date2TextField(label: 'Statement 2', hint: 'I’ve never broken a bone', controller: _stmt2Ctrl),
                const SizedBox(height: 10),
                Date2TextField(label: 'Statement 3', hint: 'I ran a marathon last fall', controller: _stmt3Ctrl),
                const SizedBox(height: 12),
                Text('Which one is the lie?', style: Date2Type.label()),
                const SizedBox(height: 8),
                Row(
                  children: [0, 1, 2]
                      .map((idx) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Date2Chip(
                              label: '#${idx + 1}',
                              selected: _lieIndex == idx,
                              onTap: () => setModalState(() => _lieIndex = idx),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Date2Button(
                  label: 'Send to ${widget.otherUser.firstName}',
                  onPressed: _startTwoTruths,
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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              showLogo: false,
              leading: Date2IconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
              trailing: const Date2Logo(size: 20),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BREAK THE ICE', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Icebreaker games', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Get to know each other, one round at a time.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Pick a game', style: Date2Type.label()),
                        Text('2 games', style: Date2Type.small()),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s12),

                    // 01 / QUICK PICKS — This or That (Solid #E3FF85 Lime Card matching PDF)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      decoration: BoxDecoration(
                        color: Date2Colors.action,
                        borderRadius: BorderRadius.circular(Date2Radius.r24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Date2Colors.link,
                                  borderRadius: BorderRadius.circular(Date2Radius.pill),
                                ),
                                child: Text('01 / QUICK PICKS', style: Date2Type.eyebrow(Date2Colors.canvas)),
                              ),
                              Date2IconButton(
                                icon: Icons.north_east_rounded,
                                backgroundColor: Date2Colors.canvas,
                                size: 34,
                                onTap: () => _startThisOrThat(_selectedThisOrThat ?? 'Sunrise coffee'),
                              ),
                            ],
                          ),
                          const SizedBox(height: Date2Spacing.s12),
                          Text('This or That', style: Date2Type.heading()),
                          const SizedBox(height: 4),
                          Text(
                            'Pick a side, then see what your match chose.',
                            style: Date2Type.small(Date2Colors.ink.withValues(alpha: 0.75)),
                          ),
                          const SizedBox(height: Date2Spacing.s12),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _GamePill(
                                label: 'Sunrise coffee',
                                selected: _selectedThisOrThat == 'Sunrise coffee',
                                bg: Date2Colors.canvas,
                                onTap: () => _startThisOrThat('Sunrise coffee'),
                              ),
                              Text('OR', style: Date2Type.eyebrow(Date2Colors.ink)),
                              _GamePill(
                                label: 'Late-night bites',
                                selected: _selectedThisOrThat == 'Late-night bites',
                                bg: Date2Colors.canvas,
                                onTap: () => _startThisOrThat('Late-night bites'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s16),

                    // 02 / TAKE TURNS — Two Truths & a Lie (White Card with Pink Pill matching PDF)
                    GestureDetector(
                      onTap: _openTwoTruthsComposer,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s16),
                        decoration: BoxDecoration(
                          color: Date2Colors.canvas,
                          borderRadius: BorderRadius.circular(Date2Radius.r24),
                          border: Border.all(color: Date2Colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF2E7E),
                                    borderRadius: BorderRadius.circular(Date2Radius.pill),
                                  ),
                                  child: Text('02 / TAKE TURNS', style: Date2Type.eyebrow(Date2Colors.canvas)),
                                ),
                                Date2IconButton(
                                  icon: Icons.north_east_rounded,
                                  backgroundColor: Date2Colors.surface,
                                  size: 34,
                                  onTap: _openTwoTruthsComposer,
                                ),
                              ],
                            ),
                            const SizedBox(height: Date2Spacing.s12),
                            Text('Two Truths & a Lie', style: Date2Type.heading()),
                            const SizedBox(height: 4),
                            Text(
                              'Share three statements. Can your match spot the lie?',
                              style: Date2Type.small(Date2Colors.muted),
                            ),
                            const SizedBox(height: Date2Spacing.s12),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              children: [
                                _GamePill(label: '2 truths', bg: Date2Colors.surface),
                                Text('+', style: Date2Type.label()),
                                _GamePill(label: '1 lie', bg: Date2Colors.surface),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(Date2Spacing.s12),
                      decoration: BoxDecoration(
                        color: Date2Colors.surface,
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Date2Colors.muted),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Choose a game and invite a match from chat.',
                              style: Date2Type.small(Date2Colors.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_loading && _games.isNotEmpty) ...[
                      const SizedBox(height: Date2Spacing.s16),
                      Text('Active rounds (${_games.length})', style: Date2Type.label()),
                      const SizedBox(height: Date2Spacing.s8),
                      for (final g in _games)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(Date2Spacing.s12),
                          decoration: BoxDecoration(
                            color: Date2Colors.surface,
                            borderRadius: BorderRadius.circular(Date2Radius.r12),
                          ),
                          child: Text(
                            '${g['gameType'] == 'this_or_that' ? 'This or That' : 'Two Truths & a Lie'} · ${g['status']}',
                            style: Date2Type.small(Date2Colors.ink),
                          ),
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

class _GamePill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color bg;
  final VoidCallback? onTap;

  const _GamePill({
    required this.label,
    this.selected = false,
    required this.bg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Date2Colors.ink : bg,
          borderRadius: BorderRadius.circular(Date2Radius.pill),
        ),
        child: Text(
          label,
          style: Date2Type.small(selected ? Date2Colors.action : Date2Colors.ink)
              .copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
