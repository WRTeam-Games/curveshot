import 'dart:async';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/app/version.dart';
import 'package:curveshot/core/number_format.dart';
import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/data/leaderboard/name_rules.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/widgets/hud.dart';
import 'package:curveshot/ui/widgets/leaderboard_table.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:curveshot/ui/widgets/on_screen_keyboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Run over: shows the stats, takes a name (on-screen or physical
/// keyboard), saves a new leaderboard entry straight away, then shows the
/// board with the new entry highlighted.
///
/// If nobody touches anything for [idleTimeout], the run is saved as
/// "Guest" and the game goes back to the title (attract) screen.
class GameOverOverlay extends ConsumerStatefulWidget {
  /// Creates the overlay for [game].
  const new({
    required this.game,
    required this.onPlayAgain,
    required this.onTitle,
    this.idleTimeout = const Duration(seconds: 30),
    super.key,
  });

  /// The finished game.
  final CurveShotGame game;

  /// Starts a new run.
  final VoidCallback onPlayAgain;

  /// Goes back to the title screen.
  final VoidCallback onTitle;

  /// How long to wait for input before saving as Guest.
  final Duration idleTimeout;

  @override
  ConsumerState<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends ConsumerState<GameOverOverlay> {
  String _name = '';
  String? _error;
  LeaderboardEntry? _saved;
  int _rank = 0;
  int _todayRank = 0;
  bool _saving = false;
  BoardView _view = BoardView.today;
  Timer? _idle;
  final FocusNode _focus = FocusNode(debugLabel: 'name entry');

  @override
  void initState() {
    super.initState();
    // Every run starts with an empty name: the next player types their own.
    _restartIdle();
    // The game widget already holds keyboard focus, so `autofocus` alone
    // never moves it here. Take it once the overlay is on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _grabKeyboard());
  }

  void _grabKeyboard() {
    if (mounted && _saved == null && !_focus.hasFocus) _focus.requestFocus();
  }

  @override
  void dispose() {
    _idle?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _restartIdle() {
    _idle?.cancel();
    _idle = Timer(widget.idleTimeout, _onIdle);
  }

  Future<void> _onIdle() async {
    if (!mounted) return;
    if (_saved == null) await _save(guest: true);
    if (mounted) widget.onTitle();
  }

  void _type(String ch) {
    _restartIdle();
    if (_saved != null) return;
    if (_name.length >= NameRules.maxLength) return;
    ref.read(audioServiceProvider).play(Sfx.uiClick);
    setState(() {
      _name += ch;
      _error = null;
    });
  }

  void _backspace() {
    _restartIdle();
    if (_saved != null || _name.isEmpty) return;
    ref.read(audioServiceProvider).play(Sfx.uiClick);
    setState(() {
      _name = _name.substring(0, _name.length - 1);
      _error = null;
    });
  }

  Future<void> _save({bool guest = false}) async {
    if (_saving || _saved != null) return;
    final name = guest ? NameRules.guest : NameRules.clean(_name);
    if (!guest) {
      final error = NameRules.validate(name);
      if (error != null) {
        setState(() => _error = error);
        return;
      }
    }
    _saving = true;
    final run = widget.game.run;
    final s = run.scoring;
    final entry = LeaderboardEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}-${run.seed}',
      name: name,
      score: s.score,
      distanceMeters: run.bestDistance.floor(),
      badKills: s.badKills,
      goodHits: s.goodHits,
      propsBroken: s.propsBroken,
      bestCombo: s.bestCombo,
      seed: run.seed,
      playedAt: DateTime.now(),
      appVersion: appVersion,
      bulletColor: widget.game.settings.bulletColor,
    );
    final int rank;
    try {
      rank = await ref.read(leaderboardProvider.notifier).add(entry);
    } on Object {
      // Storage failed: say so and let them try again, rather than leave
      // the screen stuck on saving.
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save. Try again';
        });
      }
      return;
    }
    final all = ref.read(leaderboardProvider).value ?? const [];
    final today = boardEntries(all, BoardView.today, limit: 1 << 30);
    if (!mounted) return;
    ref.read(audioServiceProvider).play(Sfx.uiConfirm);
    setState(() {
      _saved = entry;
      _rank = rank;
      _todayRank = today.indexWhere((e) => e.id == entry.id) + 1;
      _saving = false;
    });
    _restartIdle();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_saved != null) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      unawaited(_save());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace) {
      _backspace();
      return KeyEventResult.handled;
    }
    final ch = event.character;
    if (ch != null && ch.length == 1 && RegExp('[A-Za-z0-9 ]').hasMatch(ch)) {
      _type(ch.toUpperCase());
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        _restartIdle();
        _grabKeyboard();
      },
      child: ColoredBox(
        color: Palette.night.withValues(alpha: 0.88),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              // A phone held sideways is too short for the summary above
              // a full keyboard: put them side by side and fit the lot on
              // screen, so OK is never below the fold.
              final short = box.maxHeight < 560 && box.maxWidth > box.maxHeight;
              if (_saved == null && short) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _entryView(wide: true),
                    ),
                  ),
                );
              }
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: _saved == null ? _entryView() : _resultView(),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _stats({bool compact = false}) {
    final run = widget.game.run;
    final s = run.scoring;
    Widget stat(String label, String value, Color color) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Palette.hot(color, 0.2),
              shadows: neonShadows(color, strength: 0.35),
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: Palette.muted),
          ),
        ],
      ),
    );
    return Column(
      children: [
        RollingScore(score: s.score, countFrom: 0, fontSize: compact ? 60 : 76),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            stat('NEAR MISSES', groupDigits(run.nearMisses), Palette.cyan),
            stat('BAD GUYS', groupDigits(s.badKills), Palette.enemy),
            stat('GOOD GUYS HIT', groupDigits(s.goodHits), Palette.friend),
            stat('PROPS', groupDigits(s.propsBroken), Palette.orange),
            stat('BEST COMBO', 'x${groupDigits(s.bestCombo)}', Palette.gold),
          ],
        ),
      ],
    );
  }

  Widget _entryView({bool wide = false}) {
    final summary = <Widget>[
      Text(
        'RUN OVER',
        style: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w900,
          letterSpacing: 4,
          color: Palette.white,
          shadows: neonShadows(Palette.magenta),
        ),
      ),
      _stats(compact: wide),
    ];
    final entry = <Widget>[
      Text(
        'ENTER YOUR NAME',
        style: TextStyle(
          fontSize: 20,
          letterSpacing: 3,
          fontWeight: FontWeight.w800,
          color: Palette.cyan,
          shadows: neonShadows(Palette.cyan, strength: 0.4),
        ),
      ),
      const SizedBox(height: 8),
      Container(
        width: 520,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        decoration: ShapeDecoration(
          color: Palette.navy,
          shape: BeveledRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: _error == null ? Palette.cyan : Palette.danger,
              width: 2,
            ),
          ),
          shadows: [
            BoxShadow(
              color: (_error == null ? Palette.cyan : Palette.danger)
                  .withValues(alpha: 0.2),
              blurRadius: 14,
            ),
          ],
        ),
        child: Text(
          _name.isEmpty ? '_' : '${_name}_',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            letterSpacing: 4,
            color: Palette.white,
          ),
        ),
      ),
      SizedBox(
        height: 30,
        child: _error == null
            ? Text(
                '${_name.length}/${NameRules.maxLength}',
                style: const TextStyle(fontSize: 16, color: Palette.muted),
              )
            : Text(
                _error!,
                style: const TextStyle(fontSize: 18, color: Palette.danger),
              ),
      ),
      OnScreenKeyboard(
        onKey: _type,
        onBackspace: _backspace,
        onDone: () => unawaited(_save()),
      ),
    ];
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: wide
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 360,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: summary,
                  ),
                ),
                const SizedBox(width: 28),
                SizedBox(
                  width: 600,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: entry,
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [...summary, const SizedBox(height: 16), ...entry],
            ),
    );
  }

  Widget _resultView() {
    final all = ref.watch(leaderboardProvider).value ?? const [];
    final entries = boardEntries(all, _view);
    final saved = _saved!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${saved.name}: ${groupDigits(saved.score)}',
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: Palette.gold,
            shadows: neonShadows(Palette.orange, strength: 0.6),
          ),
        ),
        Text(
          'TODAY #$_todayRank   ALL-TIME #$_rank',
          style: const TextStyle(fontSize: 24, color: Palette.white),
        ),
        const SizedBox(height: 16),
        SegmentedButton<BoardView>(
          segments: const [
            ButtonSegment(value: BoardView.today, label: Text('TODAY')),
            ButtonSegment(value: BoardView.allTime, label: Text('ALL-TIME')),
          ],
          selected: {_view},
          onSelectionChanged: (v) {
            _restartIdle();
            setState(() => _view = v.first);
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 300,
          child: LeaderboardTable(entries: entries, highlightId: saved.id),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            NeonButton(
              label: 'Play again',
              autofocus: true,
              onPressed: widget.onPlayAgain,
            ),
            NeonButton(
              label: 'Title',
              color: Palette.magenta,
              onPressed: widget.onTitle,
            ),
          ],
        ),
      ],
    );
  }
}
