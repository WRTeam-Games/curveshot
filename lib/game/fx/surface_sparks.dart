import 'dart:typed_data';
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Short-lived sparks thrown off while the bullet slides on a surface.
///
/// A fixed-size particle array: no allocations while playing. Uses its own
/// cosmetic RNG so it never disturbs the seeded level generation.
class SurfaceSparks extends Component with HasGameReference<CurveShotGame> {
  /// Creates the spark emitter.
  new() : super(priority: 25);

  static const int _capacity = GameTuning.sparkCapacity;

  final Float64List _x = Float64List(_capacity);
  final Float64List _y = Float64List(_capacity);
  final Float64List _vx = Float64List(_capacity);
  final Float64List _vy = Float64List(_capacity);
  final Float64List _life = Float64List(_capacity);
  int _next = 0;
  double _emitDebt = 0;

  final SeededRng _rng = SeededRng(0x5EED);
  final Paint _paint = Paint()
    ..blendMode = BlendMode.plus
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.4;

  @override
  void onMount() {
    super.onMount();
    game.stepListeners.add(_onStep);
  }

  @override
  void onRemove() {
    game.stepListeners.remove(_onStep);
    super.onRemove();
  }

  void _onStep(double dt) {
    final b = game.run.bullet;
    if (!game.run.frozen && b.contact != SurfaceContact.none) {
      _emitDebt += GameTuning.sparkRate * dt;
      final side = b.contact == SurfaceContact.floor ? 1.0 : -1.0;
      final surfaceY = side > 0 ? b.floorY : b.ceilingY;
      while (_emitDebt >= 1) {
        _emitDebt -= 1;
        _spawn(b.x - GameTuning.bulletHalfLength * 0.4, surfaceY, b.vx, side);
      }
    } else {
      _emitDebt = 0;
    }

    for (var i = 0; i < _capacity; i++) {
      if (_life[i] <= 0) continue;
      _life[i] -= dt;
      _vy[i] += GameTuning.gravity * 0.35 * dt * (_vy[i] >= 0 ? 1 : -1);
      _x[i] += _vx[i] * dt;
      _y[i] += _vy[i] * dt;
    }
  }

  void _spawn(double x, double y, double speed, double side) {
    final i = _next;
    _next = (_next + 1) % _capacity;
    _x[i] = x;
    _y[i] = y;
    // Thrown backward relative to the bullet, bouncing away from the surface.
    _vx[i] = speed * _rng.range(0.1, 0.6);
    _vy[i] = -side * _rng.range(120, 420);
    _life[i] = GameTuning.sparkLife * _rng.range(0.5, 1);
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _capacity; i++) {
      final life = _life[i];
      if (life <= 0) continue;
      final t = (life / GameTuning.sparkLife).clamp(0.0, 1.0);
      _paint.color = Color.lerp(
        Palette.orange,
        Palette.gold,
        t,
      )!.withValues(alpha: t);
      final x = _x[i];
      final y = _y[i];
      canvas.drawLine(
        Offset(x, y),
        Offset(x - _vx[i] * 0.02, y - _vy[i] * 0.02),
        _paint,
      );
    }
  }
}
