import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Draws the solid floor and ceiling bands across the visible world.
class Corridor extends Component with HasGameReference<CurveshotGame> {
  /// Creates the corridor renderer.
  new() : super(priority: 10);

  static const double _tickSpacing = 120;

  final Paint _fill = Paint()..color = Palette.ground;
  final Paint _edgeGlow = Paint()
    ..color = Palette.cyan.withValues(alpha: 0.22)
    ..strokeWidth = 12
    ..blendMode = BlendMode.plus;
  final Paint _edge = Paint()
    ..color = Palette.cyan
    ..strokeWidth = 2.5;
  final Paint _tick = Paint()
    ..color = Palette.magenta.withValues(alpha: 0.45)
    ..strokeWidth = 2;

  @override
  void render(Canvas canvas) {
    final left = game.viewLeft - 40;
    final right = game.viewLeft + game.viewWidth + 40;
    const top = GameTuning.ceilingY;
    const bottom = GameTuning.floorY;

    canvas
      ..drawRect(Rect.fromLTRB(left, 0, right, top), _fill)
      ..drawRect(
        Rect.fromLTRB(left, bottom, right, GameTuning.worldHeight),
        _fill,
      );

    // Slanted hash marks inside the bands make speed readable.
    final first = (left / _tickSpacing).floor() * _tickSpacing;
    for (var x = first; x < right; x += _tickSpacing) {
      canvas
        ..drawLine(Offset(x, bottom + 10), Offset(x - 18, bottom + 34), _tick)
        ..drawLine(Offset(x, top - 10), Offset(x - 18, top - 34), _tick);
    }

    canvas
      ..drawLine(Offset(left, top), Offset(right, top), _edgeGlow)
      ..drawLine(Offset(left, bottom), Offset(right, bottom), _edgeGlow)
      ..drawLine(Offset(left, top), Offset(right, top), _edge)
      ..drawLine(Offset(left, bottom), Offset(right, bottom), _edge);
  }
}
