import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Screen-space backdrop: a navy-to-violet gradient and a slow parallax grid.
///
/// The full parallax stack (skyline, dust, speed lines) comes in M4.
class Background extends Component with HasGameReference<CurveShotGame> {
  /// Creates the backdrop.
  new();

  static const double _parallax = 0.25;
  static const double _gridSpacing = 90;

  final Paint _gradient = Paint();
  final Paint _grid = Paint()
    ..color = Palette.violet.withValues(alpha: 0.55)
    ..strokeWidth = 1;
  Size _size = Size.zero;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _size = Size(size.x, size.y);
    _gradient.shader = Gradient.linear(
      Offset.zero,
      Offset(0, size.y),
      const [Palette.night, Palette.navy, Palette.violet],
      const [0, 0.55, 1],
    );
  }

  @override
  void render(Canvas canvas) {
    if (_size.isEmpty) return;
    canvas.drawRect(Offset.zero & _size, _gradient);

    final zoom = game.camera.viewfinder.zoom;
    final spacing = _gridSpacing * zoom;
    if (spacing < 4) return;
    final shift = (game.viewLeft * _parallax * zoom) % spacing;
    for (var x = -shift; x < _size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, _size.height), _grid);
    }
    for (var y = spacing * 0.5; y < _size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(_size.width, y), _grid);
    }
  }
}
