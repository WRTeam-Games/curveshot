import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Draws the bullet at its interpolated sim position. Holds no rules.
///
/// A dark glass casing with a long, sharply pointed tip, outlined as a
/// neon tube in the colour the player picked, with a white-hot core line
/// and a soft halo, so it reads as fast even when still.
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
  final Paint _halo = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
  final Paint _bloom = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus;
  Color? _paintedFor;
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
  }

  /// Rebuilds the colour-dependent shaders when the bullet colour changes.
  void _applyColor(Color c) {
    _paintedFor = c;
    _casingPaint.shader = Gradient.linear(
      const Offset(0, -_r),
      const Offset(0, _r),
      [Palette.hot(c, 0.75), const Color(0xFF1A2050), Palette.night],
      const [0, 0.45, 1],
    );
    _tipPaint.shader = Gradient.linear(
      const Offset(0, -_r),
      const Offset(0, _r),
      [Palette.hot(c, 0.85), c, Color.lerp(c, Palette.night, 0.55)!],
      const [0, 0.5, 1],
    );
    _glow.shader = Gradient.radial(const Offset(6, 0), 40, [
      c.withValues(alpha: 0.38),
      c.withValues(alpha: 0),
    ]);
    _ring.color = c;
    _halo.color = c.withValues(alpha: 0.85);
    _bloom.color = c.withValues(alpha: 0.5);
    _outline.color = Palette.hot(c, 0.7);
  }

  @override
  void render(Canvas canvas) {
    final run = game.run;
    final color = game.bulletColor;
    if (color != _paintedFor) _applyColor(color);
    // Blink while invulnerable after losing a shield.
    if (run.invulnerable > 0 && (run.invulnerable * 12).floor().isOdd) return;
    final body = run.bullet;
    final alpha = game.alpha;

    canvas
      ..save()
      ..translate(body.renderX(alpha), body.renderY(alpha))
      ..rotate(body.renderAngle(alpha));
    if (game.highQuality) {
      canvas
        ..drawCircle(const Offset(6, 0), 40, _glow)
        ..drawPath(_casing, _halo)
        ..drawPath(_tip, _halo);
    }
    canvas
      ..drawPath(_casing, _bloom)
      ..drawPath(_tip, _bloom)
      ..drawPath(_casing, _casingPaint)
      ..drawRect(const Rect.fromLTRB(_back + 5, -_r, _back + 8, _r), _ring)
      ..drawPath(_tip, _tipPaint)
      ..drawPath(_highlight, _shine)
      ..drawPath(_casing, _outline)
      ..drawPath(_tip, _outline)
      ..restore();
  }
}
