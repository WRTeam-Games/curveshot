import 'dart:math' as math;
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';
import 'package:flame/components.dart';

/// Draws every obstacle in the visible chunks. Holds no rules: positions
/// come from the obstacles' own motion functions at the render time.
class ObstacleLayer extends Component with HasGameReference<CurveShotGame> {
  /// Creates the obstacle renderer.
  new() : super(priority: 15);

  static const int _cogTeeth = 10;
  static const int _sawTeeth = 14;

  final Path _cog = Path();
  final Path _saw = Path();
  final Path _spike = Path();

  final Paint _blockFill = Paint()..color = const Color(0xFF1A0E45);
  final Paint _blockEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..color = Palette.cyan;
  final Paint _glow = Paint()
    ..style = PaintingStyle.stroke
    ..blendMode = BlendMode.plus;
  final Paint _spikeFill = Paint()..color = const Color(0xFF3A0B3F);
  final Paint _spikeEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round
    ..color = Palette.magenta;
  final Paint _pillarEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..color = Palette.orange;
  final Paint _cogFill = Paint()..color = const Color(0xFF241046);
  final Paint _cogEdge = Paint()
    ..style = PaintingStyle.stroke
    ..color = Palette.gold;
  final Paint _sawFill = Paint()..color = const Color(0xFF3B0A1A);
  final Paint _sawEdge = Paint()
    ..style = PaintingStyle.stroke
    ..color = Palette.danger;
  final Paint _rail = Paint()
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.round
    ..color = Palette.muted.withValues(alpha: 0.55);
  final Paint _pathDebug = Paint()
    ..color = Palette.white.withValues(alpha: 0.5)
    ..strokeWidth = 2;

  @override
  Future<void> onLoad() async {
    // Unit gear: teeth around a radius-1 circle.
    for (var i = 0; i < _cogTeeth * 2; i++) {
      final a0 = i * math.pi / _cogTeeth;
      final a1 = (i + 1) * math.pi / _cogTeeth;
      final r = i.isEven ? 1.0 : 0.78;
      if (i == 0) _cog.moveTo(math.cos(a0) * r, math.sin(a0) * r);
      _cog
        ..lineTo(math.cos(a0) * r, math.sin(a0) * r)
        ..lineTo(math.cos(a1) * r, math.sin(a1) * r);
    }
    _cog
      ..close()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: 0.28));

    // Unit saw: hooked teeth.
    for (var i = 0; i < _sawTeeth; i++) {
      final a0 = i * 2 * math.pi / _sawTeeth;
      final a1 = (i + 0.7) * 2 * math.pi / _sawTeeth;
      final a2 = (i + 1) * 2 * math.pi / _sawTeeth;
      if (i == 0) _saw.moveTo(math.cos(a0) * 0.8, math.sin(a0) * 0.8);
      _saw
        ..lineTo(math.cos(a1), math.sin(a1))
        ..lineTo(math.cos(a2) * 0.8, math.sin(a2) * 0.8);
    }
    _saw
      ..close()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: 0.18));

    // Unit spike pointing up: base from 0 to 1, tip at height 1.
    _spike
      ..moveTo(0, 0)
      ..lineTo(0.5, -1)
      ..lineTo(1, 0)
      ..close();
  }

  @override
  void render(Canvas canvas) {
    final run = game.run;
    final t = run.frozen || run.isOver
        ? run.time
        : run.time + game.alpha * game.clock.step;
    final left = game.viewLeft - 80;
    final right = game.viewLeft + game.viewWidth + 80;

    for (final chunk in run.level.chunks) {
      if (chunk.endX < left || chunk.startX > right) continue;
      for (final o in chunk.obstacles) {
        if (o.maxX < left || o.minX > right) continue;
        switch (o.kind) {
          case ObstacleKind.spikes:
            _drawSpikes(canvas, o);
          case ObstacleKind.block:
            _drawRect(canvas, o.x, o.y, o.w, o.h, _blockEdge, Palette.cyan);
          case ObstacleKind.pillar:
            final top = o.topAt(t);
            _drawRect(
              canvas,
              o.x,
              top,
              o.w,
              o.bottomAt(t) - top,
              _pillarEdge,
              Palette.orange,
            );
          case ObstacleKind.cog:
            _drawSpinner(
              canvas,
              o.x,
              o.y,
              o.radius,
              o.cogAngle(t),
              _cog,
              _cogFill,
              _cogEdge,
              Palette.gold,
            );
          case ObstacleKind.saw:
            final p = o.sawProgress(t);
            canvas.drawLine(
              Offset(o.x, o.y),
              Offset(o.x + o.railX, o.y + o.railY),
              _rail,
            );
            _drawSpinner(
              canvas,
              o.x + o.railX * p,
              o.y + o.railY * p,
              o.radius,
              t * 9,
              _saw,
              _sawFill,
              _sawEdge,
              Palette.danger,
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

  void _drawRect(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    Paint edge,
    Color glow,
  ) {
    final rect = Rect.fromLTWH(x, y, w, h);
    _glow
      ..color = glow.withValues(alpha: 0.18)
      ..strokeWidth = 10;
    canvas
      ..drawRect(rect, _blockFill)
      ..drawRect(rect, _glow)
      ..drawRect(rect, edge);
  }

  void _drawSpikes(Canvas canvas, Obstacle o) {
    final count = math.max(1, (o.w / GameTuning.spikeWidth).round());
    final cell = o.w / count;
    final baseY = o.onCeiling ? o.y : o.y + o.h;
    final dir = o.onCeiling ? -1.0 : 1.0;
    _glow
      ..color = Palette.magenta.withValues(alpha: 0.2)
      ..strokeWidth = 8;
    for (var i = 0; i < count; i++) {
      canvas
        ..save()
        ..translate(o.x + i * cell, baseY)
        ..scale(cell, o.h * dir)
        ..drawPath(_spike, _spikeFill)
        ..restore()
        ..save()
        ..translate(o.x + i * cell, baseY);
      // Stroke without scaling so line width stays even.
      final tipY = -o.h * dir;
      canvas
        ..drawLine(Offset.zero, Offset(cell / 2, tipY), _glow)
        ..drawLine(Offset(cell / 2, tipY), Offset(cell, 0), _glow)
        ..drawLine(Offset.zero, Offset(cell / 2, tipY), _spikeEdge)
        ..drawLine(Offset(cell / 2, tipY), Offset(cell, 0), _spikeEdge)
        ..restore();
    }
  }

  void _drawSpinner(
    Canvas canvas,
    double x,
    double y,
    double r,
    double angle,
    Path shape,
    Paint fill,
    Paint edge,
    Color glow,
  ) {
    edge.strokeWidth = 2.5 / r;
    _glow
      ..color = glow.withValues(alpha: 0.22)
      ..strokeWidth = 9 / r;
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(angle)
      ..scale(r)
      ..drawPath(shape, fill)
      ..drawPath(shape, _glow)
      ..drawPath(shape, edge)
      ..restore();
  }
}
