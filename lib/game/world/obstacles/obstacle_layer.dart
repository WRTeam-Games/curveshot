import 'dart:math' as math;
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';
import 'package:flame/components.dart';

/// Draws every obstacle in the visible chunks in dark steel grown out of
/// the floor or ceiling. Everything here hurts, so it is marked in hot
/// pink ("pink hurts"): walls, tunnel blocks and pillars carry warning
/// stripes, pink neon rims and hot caps, and spikes, cogs and saws glow on
/// their edges. All the pink glow pulses together, like a warning light. Cogs
/// and saws hang from faint cables so they read as installed, not floating.
///
/// Holds no rules: positions come from the obstacles' own motion functions.
class ObstacleLayer extends Component with HasGameReference<CurveShotGame> {
  /// Creates the obstacle renderer.
  new()
    : _wallGlowColors = List.generate(
        _pulseLevels,
        (step) => Palette.hazard.withValues(
          alpha: 0.2 + 0.2 * step / (_pulseLevels - 1),
        ),
        growable: false,
      ),
      _hotGlowColors = List.generate(
        _pulseLevels,
        (step) => Palette.hazard.withValues(
          alpha: 0.25 + 0.25 * step / (_pulseLevels - 1),
        ),
        growable: false,
      ),
      _faceColors = List.generate(
        _pulseLevels,
        (step) => Palette.hazard.withValues(
          alpha: 0.42 + 0.2 * step / (_pulseLevels - 1),
        ),
        growable: false,
      ),
      _wallRimColors = List.generate(
        _pulseLevels,
        (step) => Palette.hot(
          Palette.hazard,
          0.15 + 0.25 * step / (_pulseLevels - 1),
        ),
        growable: false,
      ),
      super(priority: 15);

  static const int _cogTeeth = 10;
  static const int _sawTeeth = 14;
  static const int _pulseLevels = 256;
  static const double _band = GameTuning.surfaceThickness;

  final List<Color> _wallGlowColors;
  final List<Color> _hotGlowColors;
  final List<Color> _wallRimColors;
  final List<Color> _faceColors;
  int _lastPulseStep = -1;

  final Path _cog = Path();
  final Path _saw = Path();
  final Path _spikes = Path();
  final Path _outline = Path();

  final Paint _fill = Paint()..color = Palette.ground;
  final Paint _face = Paint()..color = Palette.steel;

  /// The solid, pulsing pink body of everything that hurts.
  final Paint _hazardFace = Paint()..color = Palette.hazard;
  final Paint _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeJoin = StrokeJoin.round
    ..color = Palette.rim;
  final Paint _hot = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = Palette.hazard;
  final Paint _hotGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 9
    ..strokeCap = StrokeCap.round
    ..blendMode = BlendMode.plus
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
    ..color = Palette.hazard.withValues(alpha: 0.5);
  final Paint _hotFill = Paint()..color = Palette.hazard;
  // Dark warning stripes across the pink body.
  final Paint _stripe = Paint()
    ..strokeWidth = 8
    ..color = Palette.night.withValues(alpha: 0.4);
  final Paint _wallRim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2
    ..strokeJoin = StrokeJoin.round
    ..color = Palette.hazard;
  final Paint _wallGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 10
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
    ..color = Palette.hazard.withValues(alpha: 0.45);
  final Paint _cable = Paint()
    ..strokeWidth = 1.5
    ..color = const Color(0xFF2A2550);
  final Paint _track = Paint()
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.round
    ..color = Palette.steel;
  final Paint _trackRim = Paint()
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round
    ..color = Palette.rim.withValues(alpha: 0.55);
  final Paint _pathDebug = Paint()
    ..color = Palette.white.withValues(alpha: 0.5)
    ..strokeWidth = 2;

  @override
  Future<void> onLoad() async {
    // Unit gear: teeth around a radius-1 circle.
    for (var i = 0; i < _cogTeeth * 2; i++) {
      final a0 = i * math.pi / _cogTeeth;
      final a1 = (i + 1) * math.pi / _cogTeeth;
      final r = i.isEven ? 1.0 : 0.8;
      if (i == 0) _cog.moveTo(math.cos(a0) * r, math.sin(a0) * r);
      _cog
        ..lineTo(math.cos(a0) * r, math.sin(a0) * r)
        ..lineTo(math.cos(a1) * r, math.sin(a1) * r);
    }
    _cog.close();

    // Unit saw: hooked teeth.
    for (var i = 0; i < _sawTeeth; i++) {
      final a0 = i * 2 * math.pi / _sawTeeth;
      final a1 = (i + 0.7) * 2 * math.pi / _sawTeeth;
      final a2 = (i + 1) * 2 * math.pi / _sawTeeth;
      if (i == 0) _saw.moveTo(math.cos(a0) * 0.82, math.sin(a0) * 0.82);
      _saw
        ..lineTo(math.cos(a1), math.sin(a1))
        ..lineTo(math.cos(a2) * 0.82, math.sin(a2) * 0.82);
    }
    _saw.close();
  }

  @override
  void render(Canvas canvas) {
    final run = game.run;
    final t = run.frozen || run.isOver
        ? run.time
        : run.time + game.alpha * game.clock.step;
    final left = game.viewLeft - 80;
    final right = game.viewLeft + game.viewWidth + 80;
    final hq = game.highQuality;
    // One shared warning pulse for every hazard on screen.
    final pulse = 0.5 + 0.5 * math.sin(t * 5.5);
    final pulseStep = (pulse * (_pulseLevels - 1)).round();
    if (pulseStep != _lastPulseStep) {
      _lastPulseStep = pulseStep;
      _wallGlow.color = _wallGlowColors[pulseStep];
      _hotGlow.color = _hotGlowColors[pulseStep];
      _wallRim.color = _wallRimColors[pulseStep];
      _hazardFace.color = _faceColors[pulseStep];
    }

    for (final chunk in run.level.chunks) {
      if (chunk.endX < left || chunk.startX > right) continue;
      for (final o in chunk.obstacles) {
        if (o.maxX < left || o.minX > right) continue;
        switch (o.kind) {
          case ObstacleKind.spikes:
            _drawSpikes(canvas, o, hq);
          case ObstacleKind.block:
            _drawStructure(canvas, o.x, o.y, o.w, o.h, hq, t);
          case ObstacleKind.pillar:
            final top = o.topAt(t);
            final bottom = o.bottomAt(t);
            _drawStructure(canvas, o.x, top, o.w, bottom - top, hq, t);
          case ObstacleKind.cog:
            _drawCable(canvas, o.x, o.y);
            _drawSpinner(canvas, o.x, o.y, o.radius, o.cogAngle(t), _cog, hq);
          case ObstacleKind.saw:
            final p = o.sawProgress(t);
            final x0 = o.x;
            final y0 = o.y;
            final x1 = o.x + o.railX;
            final y1 = o.y + o.railY;
            _drawCable(canvas, (x0 + x1) / 2, (y0 + y1) / 2);
            canvas
              ..drawLine(Offset(x0, y0), Offset(x1, y1), _track)
              ..drawLine(Offset(x0, y0), Offset(x1, y1), _trackRim);
            _drawSpinner(
              canvas,
              x0 + o.railX * p,
              y0 + o.railY * p,
              o.radius,
              t * 9,
              _saw,
              hq,
            );
        }
      }
      if (game.showSafePath) {
        for (var i = 0; i < chunk.pathCount; i += 6) {
          canvas.drawCircle(
            Offset(chunk.pathX[i], chunk.pathY[i]),
            1.6,
            _pathDebug,
          );
        }
      }
    }
  }

  /// A solid piece grown out of the floor or ceiling. Everything that
  /// hurts has a solid, pulsing hot-pink body with dark warning stripes and
  /// a bright pink rim, so it reads as "danger" at a glance and never like
  /// the hollow outlines of characters and props. Its free end carries a
  /// hot cap.
  void _drawStructure(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    bool hq,
    double t,
  ) {
    final fromCeiling = y <= GameTuning.ceilingY + 0.5;
    final fromFloor = y + h >= GameTuning.floorY - 0.5;
    // Extend into the band so there is no seam where it attaches.
    final top = fromCeiling ? y - _band : y;
    final bottom = fromFloor ? y + h + _band : y + h;
    // Diagonal warning stripes across the visible face.
    canvas
      ..drawRect(Rect.fromLTRB(x, top, x + w, bottom), _fill)
      ..drawRect(Rect.fromLTRB(x + 3, y, x + w - 3, y + h), _hazardFace)
      ..save()
      ..clipRect(Rect.fromLTRB(x + 5, y, x + w - 5, y + h));
    const step = 26.0;
    final start = y - w - ((y - w) % step);
    for (var sy = start; sy < y + h; sy += step) {
      canvas.drawLine(Offset(x, sy + w), Offset(x + w, sy), _stripe);
    }
    canvas.restore();

    // Exposed outline: both sides, plus the free end.
    final path = _outline
      ..reset()
      ..moveTo(x, fromCeiling ? y : y + h);
    if (fromCeiling) {
      path
        ..lineTo(x, y + h)
        ..lineTo(x + w, y + h)
        ..lineTo(x + w, y);
    } else {
      path
        ..lineTo(x, y)
        ..lineTo(x + w, y)
        ..lineTo(x + w, y + h);
    }
    if (hq) canvas.drawPath(path, _wallGlow);
    canvas.drawPath(path, _wallRim);

    // Hot cap on each free end (both ends for a floating block).
    final pulse = 0.55 + 0.45 * math.sin(t * 6 + x * 0.01);
    _hotFill.color = Palette.hazard.withValues(alpha: 0.65 + 0.35 * pulse);
    if (!fromCeiling) _hotCap(canvas, x, y, w, hq);
    if (!fromFloor) _hotCap(canvas, x, y + h - 6, w, hq);
    _hotFill.color = Palette.hazard;
  }

  void _hotCap(Canvas canvas, double x, double y, double w, bool hq) {
    canvas.drawRect(Rect.fromLTWH(x + 2, y, w - 4, 6), _hotFill);
    if (hq) {
      canvas.drawLine(Offset(x + 4, y + 3), Offset(x + w - 4, y + 3), _hotGlow);
    }
  }

  void _drawSpikes(Canvas canvas, Obstacle o, bool hq) {
    final count = math.max(1, (o.w / GameTuning.spikeWidth).round());
    final cell = o.w / count;
    final base = o.onCeiling ? o.y : o.y + o.h;
    final dir = o.onCeiling ? 1.0 : -1.0;
    final tip = base + dir * o.h;

    // A low base plate in the band's material.
    canvas.drawRect(
      Rect.fromLTRB(
        o.x - 4,
        o.onCeiling ? base - _band : base - 6,
        o.x + o.w + 4,
        o.onCeiling ? base + 6 : base + _band,
      ),
      _fill,
    );

    _spikes.reset();
    for (var i = 0; i < count; i++) {
      final x0 = o.x + i * cell;
      _spikes
        ..moveTo(x0, base)
        ..lineTo(x0 + cell / 2, tip)
        ..lineTo(x0 + cell, base);
    }
    // Same look as the walls: dark steel with red warning stripes and a
    // glowing red outline.
    if (hq) canvas.drawPath(_spikes, _wallGlow);
    final top = math.min(base, tip);
    final bottom = math.max(base, tip);
    canvas
      ..drawPath(_spikes, _hazardFace)
      ..save()
      ..clipPath(_spikes);
    const step = 26.0;
    final h = bottom - top;
    final start = top - h - ((top - h) % step);
    for (var sy = start; sy < bottom + o.w; sy += step) {
      canvas.drawLine(
        Offset(o.x, sy + h),
        Offset(o.x + o.w, sy + h - o.w),
        _stripe,
      );
    }
    canvas
      ..restore()
      ..drawPath(_spikes, _wallRim);

    // The top third of each spike glows brightest.
    for (var i = 0; i < count; i++) {
      final cx = o.x + i * cell + cell / 2;
      final hotY = tip - dir * o.h * 0.38;
      final halfW = cell / 2 * 0.38;
      if (hq) {
        canvas.drawLine(Offset(cx, tip), Offset(cx, hotY), _hotGlow);
      }
      canvas
        ..drawLine(Offset(cx - halfW, hotY), Offset(cx, tip), _hot)
        ..drawLine(Offset(cx, tip), Offset(cx + halfW, hotY), _hot);
    }
  }

  /// A faint support cable from the nearer surface down to (x, y).
  void _drawCable(Canvas canvas, double x, double y) {
    final toCeiling = y - GameTuning.ceilingY < GameTuning.floorY - y;
    final anchor = toCeiling ? GameTuning.ceilingY : GameTuning.floorY;
    canvas
      ..drawLine(Offset(x, anchor), Offset(x, y), _cable)
      ..drawRect(
        Rect.fromCenter(center: Offset(x, anchor), width: 16, height: 6),
        _face,
      );
  }

  void _drawSpinner(
    Canvas canvas,
    double x,
    double y,
    double r,
    double angle,
    Path teeth,
    bool hq,
  ) {
    _hot.strokeWidth = 2.4 / r;
    _hotGlow.strokeWidth = 9 / r;
    _rim.strokeWidth = 2 / r;
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(angle)
      ..scale(r)
      ..drawPath(teeth, _hazardFace);
    if (hq) canvas.drawPath(teeth, _hotGlow);
    canvas
      ..drawPath(teeth, _hot)
      ..drawCircle(Offset.zero, 0.55, _face)
      ..drawCircle(Offset.zero, 0.55, _rim)
      ..drawCircle(Offset.zero, 0.16, _fill)
      ..drawCircle(Offset.zero, 0.16, _rim)
      ..restore();
    _hot.strokeWidth = 2.4;
    _hotGlow.strokeWidth = 9;
    _rim.strokeWidth = 2;
  }
}
