import 'dart:math' as math;
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Screen-space flashes drawn over the world: a red vignette when hurt and
/// a short bright flash at distance milestones.
class ScreenFlash extends Component with HasGameReference<CurveShotGame> {
  /// Creates the flash layer.
  new() : super(priority: 100);

  double _damage = 0;
  double _milestone = 0;
  final Paint _vignette = Paint();
  final Paint _wash = Paint()..blendMode = BlendMode.plus;
  Size _shaderSize = Size.zero;

  /// Starts a red vignette at [strength] (0 to 1).
  void damage(double strength) => _damage = math.max(_damage, strength);

  /// Starts a milestone flash.
  void milestone() => _milestone = 1;

  @override
  void update(double dt) {
    _damage = math.max(0, _damage - dt * 2.2);
    _milestone = math.max(0, _milestone - dt * 2.5);
  }

  @override
  void render(Canvas canvas) {
    if (_damage <= 0 && _milestone <= 0) return;
    final v = game.camera.viewport.size;
    final size = Size(v.x, v.y);
    if (size != _shaderSize) {
      _shaderSize = size;
      _vignette.shader = Gradient.radial(
        Offset(size.width / 2, size.height / 2),
        size.longestSide * 0.62,
        [const Color(0x00FF2040), const Color(0xFFFF2040)],
        const [0.55, 1],
      );
    }
    final rect = Offset.zero & size;
    if (_damage > 0) {
      // A paint's alpha scales its shader, so the vignette fades without
      // an offscreen layer (which would cost a full-screen pass on a hit).
      _vignette.color = Color.fromRGBO(255, 255, 255, _damage.clamp(0, 1));
      canvas.drawRect(rect, _vignette);
    }
    if (_milestone > 0) {
      _wash.color = Palette.gold.withValues(alpha: _milestone * 0.22);
      canvas.drawRect(rect, _wash);
    }
  }
}
