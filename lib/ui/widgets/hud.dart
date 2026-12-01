import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flutter/material.dart';

/// In-game HUD: the score (counting up smoothly), the combo with its
/// draining bar, shields and a pause button. Rebuilds only when the game's
/// throttled [CurveShotGame.hud] value changes.
class Hud extends StatelessWidget {
  /// Creates the HUD for [game].
  const new({required this.game, super.key});

  /// The running game.
  final CurveShotGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
        child: ValueListenableBuilder<HudData>(
          valueListenable: game.hud,
          builder: (context, data, _) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: 'Pause',
                iconSize: 40,
                color: Palette.white.withValues(alpha: 0.8),
                icon: const Icon(Icons.pause_circle_outline_rounded),
                onPressed: game.pause,
              ),
              const SizedBox(width: 8),
              IgnorePointer(child: _Combo(data: data)),
              const Spacer(),
              IgnorePointer(
                child: Column(
                  children: [
                    RollingScore(score: data.score),
                    _Level(level: data.level),
                  ],
                ),
              ),
              const Spacer(),
              IgnorePointer(child: _Shields(count: data.shields)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A score that counts up to its new value and pops a little on big gains.
class RollingScore extends StatefulWidget {
  /// Creates the counter.
  const new({
    required this.score,
    this.fontSize = 52,
    this.countFrom,
    super.key,
  });

  /// Target score.
  final int score;

  /// When set, counts up from this value when first shown.
  final int? countFrom;

  /// Text size.
  final double fontSize;

  @override
  State<RollingScore> createState() => _RollingScoreState();
}

class _RollingScoreState extends State<RollingScore>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  int _from = 0;
  int _to = 0;
  double _pop = 0;

  @override
  void initState() {
    super.initState();
    _from = _to = widget.score;
    final start = widget.countFrom;
    if (start != null && start != widget.score) {
      _from = start;
      _c
        ..duration = const Duration(milliseconds: 1200)
        ..forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(RollingScore old) {
    super.didUpdateWidget(old);
    if (widget.score == _to) return;
    _from = _shown;
    _pop = (widget.score - _to).abs() >= 50 ? 1 : 0;
    _to = widget.score;
    _c.forward(from: 0);
  }

  int get _shown =>
      (_from + (_to - _from) * Curves.easeOutCubic.transform(_c.value)).round();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final scale = 1 + 0.18 * _pop * (1 - _c.value);
        final up = _to >= _from;
        return Transform.scale(
          scale: scale,
          child: Text(
            '$_shown',
            style: TextStyle(
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: _pop > 0 && _c.isAnimating
                  ? (up ? Palette.gold : Palette.danger)
                  : Palette.white,
              shadows: neonShadows(Palette.magenta, strength: 0.55),
            ),
          ),
        );
      },
    );
  }
}

class _Combo extends StatelessWidget {
  const new({required this.data});

  final HudData data;

  @override
  Widget build(BuildContext context) {
    final active = data.combo > 1;
    return AnimatedOpacity(
      opacity: active ? 1 : 0.0,
      duration: const Duration(milliseconds: 150),
      child: SizedBox(
        width: 250,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'COMBO x${data.combo}',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Palette.gold,
                shadows: neonShadows(Palette.orange, strength: 0.6),
              ),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: data.comboFraction,
                minHeight: 7,
                color: Palette.gold,
                backgroundColor: Palette.steel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The points level under the score: every kill pays this many times more.
class _Level extends StatelessWidget {
  const new({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: Text(
        'LEVEL $level  ·  POINTS x$level',
        key: ValueKey(level),
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
          color: level > 1 ? Palette.cyan : Palette.muted,
          shadows: level > 1 ? neonShadows(Palette.cyan, strength: 0.3) : null,
        ),
      ),
    );
  }
}

class _Shields extends StatelessWidget {
  const new({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count shields left',
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < GameTuning.startingShields; i++)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: AnimatedScale(
                  scale: i < count ? 1 : 0.8,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    i < count ? Icons.shield_rounded : Icons.shield_outlined,
                    size: 36,
                    color: i < count ? Palette.cyan : Palette.muted,
                    shadows: i < count
                        ? neonShadows(Palette.cyan, strength: 0.4)
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
