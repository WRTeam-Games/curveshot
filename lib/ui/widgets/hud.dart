import 'dart:math' as math;

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/number_format.dart';
import 'package:curveshot/core/play_band.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// In-game HUD: the score (counting up smoothly), the combo inside its
/// draining ring, shields and a pause button. Rebuilds only when the game's
/// throttled [CurveShotGame.hud] value changes.
class Hud extends StatelessWidget {
  /// Creates the HUD for [game].
  const new({required this.game, super.key});

  /// The running game.
  final CurveShotGame game;

  /// Width the HUD row is laid out at before being scaled down to fit a
  /// narrow screen.
  static const double _designWidth = 720;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final band = PlayBand.fit(box.maxWidth, box.maxHeight);
        final row = _row();
        final narrow = box.maxWidth < _designWidth;
        final fitted = narrow
            ? FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: SizedBox(width: _designWidth, child: row),
              )
            : row;
        if (band.isPortrait) {
          // Upright phone: sit the HUD just above the play band.
          return Padding(
            padding: EdgeInsets.only(
              top: math.max(MediaQuery.paddingOf(context).top, band.top - 72),
              left: 4,
              right: 8,
            ),
            child: Align(alignment: Alignment.topCenter, child: fitted),
          );
        }
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
            child: Align(alignment: Alignment.topCenter, child: fitted),
          ),
        );
      },
    );
  }

  Widget _row() {
    return ValueListenableBuilder<HudData>(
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
          IgnorePointer(
            child: _Combo(game: game, data: data),
          ),
          const Spacer(),
          // Its own layer: the counter repaints on every gain without
          // dragging the rest of the HUD along.
          IgnorePointer(
            child: RepaintBoundary(child: RollingScore(score: data.score)),
          ),
          const Spacer(),
          IgnorePointer(child: _Shields(count: data.shields)),
        ],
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
            groupDigits(_shown),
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

/// Colour of the combo ring when [fraction] (0 to 1) of the combo window is
/// left: gold while there is plenty of time, then orange, then hazard red.
Color comboRingColor(double fraction) {
  final f = fraction.clamp(0.0, 1.0);
  if (f >= 0.5) return Palette.gold;
  if (f >= 0.25) {
    return Color.lerp(Palette.orange, Palette.gold, (f - 0.25) / 0.25)!;
  }
  return Color.lerp(Palette.hazard, Palette.orange, f / 0.25)!;
}

/// Below this fraction of the combo window the ring starts to pulse.
const double _pulseBelow = 0.4;

class _Combo extends StatelessWidget {
  const new({required this.game, required this.data});

  final CurveShotGame game;
  final HudData data;

  @override
  Widget build(BuildContext context) {
    final active = data.combo > 1;
    return AnimatedOpacity(
      opacity: active ? 1 : 0.0,
      duration: const Duration(milliseconds: 150),
      child: SizedBox(
        width: 250,
        child: Semantics(
          label: active ? 'Combo times ${data.combo}' : null,
          child: Row(
            children: [
              ComboRing(game: game, combo: data.combo),
              const SizedBox(width: 12),
              Text(
                'COMBO',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: Palette.gold,
                  shadows: neonShadows(Palette.orange, strength: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The combo multiplier inside a neon ring that drains with the time left
/// in the combo window. Reads the live combo timer every frame through a
/// ticker that only runs while a combo is going, and repaints without
/// rebuilding any widgets.
class ComboRing extends StatefulWidget {
  /// Creates the ring for [game] showing [combo].
  const new({required this.game, required this.combo, super.key});

  /// The running game, read for the live combo timer and settings.
  final CurveShotGame game;

  /// Combo multiplier to show. The ring is idle at 1 or less.
  final int combo;

  /// Ring diameter.
  static const double size = 92;

  @override
  State<ComboRing> createState() => _ComboRingState();
}

class _ComboRingState extends State<ComboRing>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _ComboClock _clock = _ComboClock();
  late final _ComboRingPainter _painter = _ComboRingPainter(_clock);
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ComboRing old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.combo > 1) {
      if (!_ticker.isActive) {
        _last = Duration.zero;
        _sample(0);
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _sample(dt);
  }

  void _sample(double dt) {
    final game = widget.game;
    final fraction = game.run.scoring.comboFraction;
    var phase = _clock.phase;
    var pulse = 0.0;
    if (fraction > 0 &&
        fraction < _pulseBelow &&
        !game.settings.reduceMotion &&
        !game.isPaused) {
      // Beats faster as the window runs out: 3 Hz down to 8 Hz.
      final urgency = 1 - fraction / _pulseBelow;
      phase = (phase + dt * (3 + 5 * urgency)) % 1;
      pulse =
          (0.5 - 0.5 * math.cos(phase * 2 * math.pi)) * (0.4 + 0.6 * urgency);
    } else {
      phase = 0;
    }
    _clock.set(fraction, phase, pulse);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: ComboRing.size,
      child: CustomPaint(
        painter: _painter,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: FittedBox(
              child: Text(
                'x${widget.combo}',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: Palette.white,
                  shadows: neonShadows(Palette.orange, strength: 0.5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Live ring values, sampled once per frame.
class _ComboClock extends ChangeNotifier {
  double fraction = 0;
  double phase = 0;
  double pulse = 0;

  void set(double fraction, double phase, double pulse) {
    if (fraction == this.fraction && pulse == this.pulse) {
      this.phase = phase;
      return;
    }
    this.fraction = fraction;
    this.phase = phase;
    this.pulse = pulse;
    notifyListeners();
  }
}

class _ComboRingPainter extends CustomPainter {
  new(this.clock) : super(repaint: clock);

  final _ComboClock clock;

  static const double _stroke = 8;
  static const int _steps = 64;

  /// Ring colours precomputed so painting allocates nothing.
  static final List<Color> _ramp = List.generate(
    _steps + 1,
    (i) => comboRingColor(i / _steps),
    growable: false,
  );

  final Paint _track = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _stroke
    ..color = Palette.steel;
  final Paint _arc = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _glow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
  final Paint _disc = Paint()..color = Palette.night.withValues(alpha: 0.7);

  Size _size = Size.zero;
  Rect _rect = Rect.zero;
  Offset _center = Offset.zero;
  double _radius = 0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size != _size) {
      _size = size;
      _center = size.center(Offset.zero);
      _radius = size.shortestSide / 2 - _stroke;
      _rect = Rect.fromCircle(center: _center, radius: _radius);
    }
    canvas
      ..drawCircle(_center, _radius, _disc)
      ..drawCircle(_center, _radius, _track);
    final f = clock.fraction;
    if (f <= 0) return;
    final pulse = clock.pulse;
    final color = _ramp[(f * _steps).round()];
    final sweep = 2 * math.pi * f;
    // Drains anticlockwise from 12 o'clock towards it.
    const start = -math.pi / 2;
    _glow
      ..color = color.withValues(alpha: 0.55 + 0.45 * pulse)
      ..strokeWidth = _stroke + 6 + 8 * pulse;
    _arc
      ..color = color
      ..strokeWidth = _stroke + 3 * pulse;
    canvas
      ..drawArc(_rect, start, sweep, false, _glow)
      ..drawArc(_rect, start, sweep, false, _arc);
  }

  @override
  bool shouldRepaint(_ComboRingPainter old) => old.clock != clock;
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
