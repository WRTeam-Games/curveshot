import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Draws the floor and ceiling as dark steel panels with a cool rim light.
/// Obstacles use the same material so the level reads as one structure.
class Corridor extends Component with HasGameReference<CurveShotGame> {
  /// Creates the corridor renderer.
  new() : super(priority: 10);

  static const double _panel = 160;

  final Paint _fill = Paint()..color = Palette.ground;
  final Paint _bevel = Paint()
    ..color = Palette.steel
    ..strokeWidth = 2;
  final Paint _seam = Paint()
    ..color = const Color(0xFF1C1838)
    ..strokeWidth = 1.5;
  final Paint _bolt = Paint()..color = const Color(0xFF26214A);
  final Paint _edgeGlow = Paint()
    ..color = Palette.rim.withValues(alpha: 0.16)
    ..strokeWidth = 14
    ..blendMode = BlendMode.plus;
  final Paint _edge = Paint()
    ..color = Palette.rim
    ..strokeWidth = 2;

  @override
  void render(Canvas canvas) {
    final left = game.viewLeft - 40;
    final right = game.viewLeft + game.viewWidth + 40;
    const top = GameTuning.ceilingY;
    const bottom = GameTuning.floorY;
    const h = GameTuning.worldHeight;

    canvas
      ..drawRect(Rect.fromLTRB(left, 0, right, top), _fill)
      ..drawRect(Rect.fromLTRB(left, bottom, right, h), _fill)
      // Inner bevel a few units in from the open edge.
      ..drawLine(Offset(left, top - 7), Offset(right, top - 7), _bevel)
      ..drawLine(Offset(left, bottom + 7), Offset(right, bottom + 7), _bevel);

    // Panel seams and bolts scroll with the world.
    final first = (left / _panel).floor() * _panel;
    for (var x = first; x < right; x += _panel) {
      canvas
        ..drawLine(Offset(x, 0), Offset(x, top - 9), _seam)
        ..drawLine(Offset(x, bottom + 9), Offset(x, h), _seam)
        ..drawCircle(Offset(x + 14, top - 20), 2.2, _bolt)
        ..drawCircle(Offset(x + 14, bottom + 20), 2.2, _bolt);
    }

    canvas
      ..drawLine(Offset(left, top), Offset(right, top), _edgeGlow)
      ..drawLine(Offset(left, bottom), Offset(right, bottom), _edgeGlow)
      ..drawLine(Offset(left, top), Offset(right, top), _edge)
      ..drawLine(Offset(left, bottom), Offset(right, bottom), _edge);
  }
}
