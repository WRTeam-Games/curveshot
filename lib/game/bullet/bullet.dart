import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// Draws the bullet at its interpolated sim position. Holds no rules.
class Bullet extends Component with HasGameReference<CurveShotGame> {
  /// Creates the bullet renderer.
  new() : super(priority: 30);

  final Path _casing = Path();
  final Path _tip = Path();
  final Path _band = Path();
  final Paint _glowPaint = Paint()..blendMode = BlendMode.plus;
  final Paint _casingPaint = Paint();
  final Paint _tipPaint = Paint();
  final Paint _bandPaint = Paint()..color = Palette.cyan;
  final Paint _outlinePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..color = Palette.white;

  @override
  Future<void> onLoad() async {
    const r = GameTuning.bulletRadius;
    const half = GameTuning.bulletHalfLength;
    const back = -half - r;
    const shoulder = half - 2;
    const nose = half + r + 8;

    _casing.addRRect(
      RRect.fromLTRBR(back, -r, shoulder, r, const Radius.circular(3)),
    );
    _tip
      ..moveTo(shoulder - 1, -r)
      ..quadraticBezierTo(nose - 6, -r * 0.8, nose, 0)
      ..quadraticBezierTo(nose - 6, r * 0.8, shoulder - 1, r)
      ..close();
    _band.addRect(const Rect.fromLTRB(back + 3, -r - 1, back + 7, r + 1));

    _casingPaint.shader = Gradient.linear(
      const Offset(0, -r),
      const Offset(0, r),
      const [Palette.cyan, Palette.violet, Palette.magenta],
      const [0, 0.5, 1],
    );
    _tipPaint.shader = Gradient.linear(
      const Offset(0, -r),
      const Offset(0, r),
      const [Palette.gold, Palette.orange, Color(0xFFE2561A)],
      const [0, 0.55, 1],
    );
    _glowPaint.shader = Gradient.radial(
      Offset.zero,
      nose * 1.6,
      [
        Palette.magenta.withValues(alpha: 0.45),
        Palette.cyan.withValues(alpha: 0.12),
        Palette.cyan.withValues(alpha: 0),
      ],
      const [0, 0.45, 1],
    );
  }

  @override
  void render(Canvas canvas) {
    final run = game.run;
    // Blink while invulnerable after losing a shield.
    if (run.invulnerable > 0 && (run.invulnerable * 12).floor().isOdd) return;
    final body = run.bullet;
    final alpha = game.alpha;
    final x = body.renderX(alpha);
    final y = body.renderY(alpha);
    final angle = body.renderAngle(alpha);

    canvas
      ..save()
      ..translate(x, y)
      ..rotate(angle)
      ..drawCircle(
        Offset.zero,
        (GameTuning.bulletHalfLength + 20) * 1.6,
        _glowPaint,
      )
      ..drawPath(_casing, _casingPaint)
      ..drawPath(_band, _bandPaint)
      ..drawPath(_tip, _tipPaint)
      ..drawPath(_casing, _outlinePaint)
      ..drawPath(_tip, _outlinePaint)
      ..restore();
  }
}
