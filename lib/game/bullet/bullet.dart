import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Draws the bullet at its interpolated sim position. Holds no rules.
///
/// A slim steel casing with a long, sharply pointed gold tip, a crisp
/// outline and a tight glow, so it reads as fast even when still.
class Bullet extends Component with HasGameReference<CurveShotGame> {
  /// Creates the bullet renderer.
  new() : super(priority: 30);

  // Shape in bullet space (+x is forward). The nose sits inside the
  // collision reach (GameTuning.bulletReach).
  static const double _back = -GameTuning.bulletBackExtent - 8;
  static const double _shoulder = 4;
  static const double _nose = GameTuning.bulletFrontExtent + 8;
  static const double _r = 7;

  final Path _casing = Path();
  final Path _tip = Path();
  final Path _highlight = Path();
  final Paint _glow = Paint()..blendMode = BlendMode.plus;
  final Paint _casingPaint = Paint();
  final Paint _tipPaint = Paint();
  final Paint _ring = Paint()..color = Palette.cyan;
  final Paint _shine = Paint()
    ..color = Palette.white.withValues(alpha: 0.55)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  final Paint _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..strokeJoin = StrokeJoin.miter
    ..color = Palette.white;

  @override
  Future<void> onLoad() async {
    _casing
      ..moveTo(_back + 3, -_r)
      ..lineTo(_shoulder, -_r)
      ..lineTo(_shoulder, _r)
      ..lineTo(_back + 3, _r)
      // A slight flare at the base.
      ..lineTo(_back, _r + 1.5)
      ..lineTo(_back, -_r - 1.5)
      ..close();
    // Long ogive that ends in a true point.
    _tip
      ..moveTo(_shoulder, -_r)
      ..cubicTo(_shoulder + 14, -_r, _nose - 10, -2.2, _nose, 0)
      ..cubicTo(_nose - 10, 2.2, _shoulder + 14, _r, _shoulder, _r)
      ..close();
    _highlight
      ..moveTo(_back + 6, -_r + 2.5)
      ..lineTo(_shoulder + 10, -_r + 2.5);

    _casingPaint.shader = Gradient.linear(
      const Offset(0, -_r),
      const Offset(0, _r),
      const [Color(0xFFE6F6FF), Color(0xFF6C7FA8), Color(0xFF242A4A)],
      const [0, 0.45, 1],
    );
    _tipPaint.shader = Gradient.linear(
      const Offset(0, -_r),
      const Offset(0, _r),
      const [Color(0xFFFFF1B8), Palette.orange, Color(0xFFB8420F)],
      const [0, 0.5, 1],
    );
    _glow.shader = Gradient.radial(const Offset(6, 0), 36, [
      Palette.cyan.withValues(alpha: 0.32),
      Palette.cyan.withValues(alpha: 0),
    ]);
  }

  @override
  void render(Canvas canvas) {
    final run = game.run;
    // Blink while invulnerable after losing a shield.
    if (run.invulnerable > 0 && (run.invulnerable * 12).floor().isOdd) return;
    final body = run.bullet;
    final alpha = game.alpha;

    canvas
      ..save()
      ..translate(body.renderX(alpha), body.renderY(alpha))
      ..rotate(body.renderAngle(alpha));
    if (game.highQuality) canvas.drawCircle(const Offset(6, 0), 36, _glow);
    canvas
      ..drawPath(_casing, _casingPaint)
      ..drawRect(const Rect.fromLTRB(_back + 5, -_r, _back + 8, _r), _ring)
      ..drawPath(_tip, _tipPaint)
      ..drawPath(_highlight, _shine)
      ..drawPath(_casing, _outline)
      ..drawPath(_tip, _outline)
      ..restore();
  }
}
