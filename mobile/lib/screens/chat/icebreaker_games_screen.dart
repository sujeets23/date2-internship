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
  bool _soloMode = false;
  String? _selectedThisOrThat;
  String? _selectedWouldYouRather;
  String? _selectedTrivia;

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
    if (widget.matchId.startsWith('preview-') || _soloMode) {
      if (mounted) setState(() => _loading = false);
      return;
    }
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

  Future<void> _playQuickGame({
    required String gameType,
    required String prompt,
    required String pick,
  }) async {
    if (!_soloMode && !widget.matchId.startsWith('preview-')) {
      try {
        await widget.appState.api.post('/api/chats/${widget.matchId}/games', {
          'gameType': gameType,
          'prompt': prompt,
          'pick': pick,
        });
        _loadGames();
      } catch (_) {}
    }
    if (!mounted) return;
    _showScorecard(gameTitle: prompt, myAnswer: pick);
  }

  Future<void> _startTwoTruths() async {
    final s1 = _stmt1Ctrl.text.trim();
    final s2 = _stmt2Ctrl.text.trim();
    final s3 = _stmt3Ctrl.text.trim();
    if (s1.isEmpty || s2.isEmpty || s3.isEmpty) return;

    if (!_soloMode && !widget.matchId.startsWith('preview-')) {
      try {
        await widget.appState.api.post('/api/chats/${widget.matchId}/games', {
          'gameType': 'two_truths',
          'statements': [s1, s2, s3],
          'lieIndex': _lieIndex,
        });
      } catch (_) {}
    }
    _stmt1Ctrl.clear();
    _stmt2Ctrl.clear();
    _stmt3Ctrl.clear();
    if (mounted) {
      Navigator.pop(context);
      _showScorecard(
        gameTitle: 'Two Truths & a Lie',
        myAnswer: 'Lie is #${_lieIndex + 1}',
      );
      _loadGames();
    }
  }

  void _showScorecard({required String gameTitle, required String myAnswer}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Date2Colors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Date2Spacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Date2Colors.action,
                  borderRadius: BorderRadius.circular(Date2Radius.pill),
                ),
                child: Text('COMPLETED SCORECARD', style: Date2Type.eyebrow(Date2Colors.ink)),
              ),
              const SizedBox(height: Date2Spacing.s12),
              Text(gameTitle, style: Date2Type.heading()),
              const SizedBox(height: 6),
              Text(
                _soloMode
                    ? 'Solo Mode · Your pick: $myAnswer'
                    : 'With ${widget.otherUser.firstName} · Your pick: $myAnswer',
                style: Date2Type.body(Date2Colors.muted),
              ),
              const SizedBox(height: Date2Spacing.s24),
              if (!_soloMode && !widget.matchId.startsWith('preview-'))
                Date2Button(
                  label: 'Share Scorecard in Chat',
                  onPressed: () async {
                    try {
                      await widget.appState.api.post('/api/chats/${widget.matchId}/messages', {
                        'content': '🎮 Scorecard ($gameTitle): My pick — $myAnswer',
                      });
                    } catch (_) {}
                    if (mounted) Navigator.pop(context);
                  },
                ),
              const SizedBox(height: Date2Spacing.s8),
              Date2Button(
                label: 'Done',
                variant: Date2ButtonVariant.secondary,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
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
                  label: _soloMode ? 'Finish round' : 'Send to ${widget.otherUser.firstName}',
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
                    const SizedBox(height: Date2Spacing.s12),
                    Row(
                      children: [
                        Date2Chip(
                          label: 'With ${widget.otherUser.firstName}',
                          selected: !_soloMode,
                          onTap: () => setState(() => _soloMode = false),
                        ),
                        const SizedBox(width: 8),
                        Date2Chip(
                          label: 'Solo Mode',
                          selected: _soloMode,
                          onTap: () => setState(() => _soloMode = true),
                        ),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Pick a game', style: Date2Type.label()),
                        Text('4 games', style: Date2Type.small()),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s12),

                    // 01 / QUICK PICKS — This or That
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
                                onTap: () => _playQuickGame(
                                  gameType: 'this_or_that',
                                  prompt: 'This or That: Sunrise coffee OR Late-night bites',
                                  pick: _selectedThisOrThat ?? 'Sunrise coffee',
                                ),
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
                                onTap: () {
                                  setState(() => _selectedThisOrThat = 'Sunrise coffee');
                                  _playQuickGame(
                                    gameType: 'this_or_that',
                                    prompt: 'This or That',
                                    pick: 'Sunrise coffee',
                                  );
                                },
                              ),
                              Text('OR', style: Date2Type.eyebrow(Date2Colors.ink)),
                              _GamePill(
                                label: 'Late-night bites',
                                selected: _selectedThisOrThat == 'Late-night bites',
                                bg: Date2Colors.canvas,
                                onTap: () {
                                  setState(() => _selectedThisOrThat = 'Late-night bites');
                                  _playQuickGame(
                                    gameType: 'this_or_that',
                                    prompt: 'This or That',
                                    pick: 'Late-night bites',
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s16),

                    // 02 / TAKE TURNS — Two Truths & a Lie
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

                    // 03 / TRIVIA — Compatibility Trivia
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      decoration: BoxDecoration(
                        color: Date2Colors.surface,
                        borderRadius: BorderRadius.circular(Date2Radius.r24),
                        border: Border.all(color: Date2Colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('03 / TRIVIA', style: Date2Type.eyebrow()),
                          const SizedBox(height: 4),
                          Text('Compatibility Trivia', style: Date2Type.heading()),
                          const SizedBox(height: 4),
                          Text('Ideal Sunday morning?', style: Date2Type.small(Date2Colors.muted)),
                          const SizedBox(height: Date2Spacing.s12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ['Farmers market', 'Sleep in', 'Long run', 'Art museum']
                                .map((opt) => _GamePill(
                                      label: opt,
                                      selected: _selectedTrivia == opt,
                                      bg: Date2Colors.canvas,
                                      onTap: () {
                                        setState(() => _selectedTrivia = opt);
                                        _playQuickGame(
                                          gameType: 'compatibility_trivia',
                                          prompt: 'Compatibility Trivia',
                                          pick: opt,
                                        );
                                      },
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Date2Spacing.s16),

                    // 04 / DILEMMA — Would You Rather
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      decoration: BoxDecoration(
                        color: Date2Colors.limeSoft,
                        borderRadius: BorderRadius.circular(Date2Radius.r24),
                        border: Border.all(color: Date2Colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('04 / DILEMMA', style: Date2Type.eyebrow()),
                          const SizedBox(height: 4),
                          Text('Would You Rather', style: Date2Type.heading()),
                          const SizedBox(height: 4),
                          Text('Spontaneous road trip OR Cozy rainy-day movie marathon?',
                              style: Date2Type.small(Date2Colors.muted)),
                          const SizedBox(height: Date2Spacing.s12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ['Road trip', 'Movie marathon']
                                .map((opt) => _GamePill(
                                      label: opt,
                                      selected: _selectedWouldYouRather == opt,
                                      bg: Date2Colors.canvas,
                                      onTap: () {
                                        setState(() => _selectedWouldYouRather = opt);
                                        _playQuickGame(
                                          gameType: 'would_you_rather',
                                          prompt: 'Would You Rather',
                                          pick: opt,
                                        );
                                      },
                                    ))
                                .toList(),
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
                            '${g['gameType']} · ${g['status']}',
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
