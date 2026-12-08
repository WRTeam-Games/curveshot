import 'package:curveshot/app/palette.dart';
import 'package:flutter/material.dart';

/// A small neon bullet pointing right, with a short trail, in [color].
/// Used by the colour picker and on the leaderboard, so every run shows
/// the bullet it was played with.
class BulletIcon extends StatelessWidget {
  /// Creates an icon [width] wide (height is width / 2.4).
  const new({
    required this.color,
    this.width = 40,
    this.trail = true,
    super.key,
  });

  /// Creates the icon for the bullet colour at [index] in
  /// [Palette.bulletColors], falling back to the first colour.
  factory forIndex(int index, {double width = 40, bool trail = true}) =>
      BulletIcon(
        color: Palette
            .bulletColors[index.clamp(0, Palette.bulletColors.length - 1)],
        width: width,
        trail: trail,
      );

  /// Bullet colour.
  final Color color;

  /// Width in logical pixels.
  final double width;

  /// Draw the fading trail behind the bullet.
  final bool trail;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, width / 2.4),
      painter: BulletIconPainter(color, trail: trail),
    );
  }
}

/// Paints [BulletIcon]. Public so other painters can reuse the shape.
class BulletIconPainter extends CustomPainter {
  /// Creates the painter.
  new(this.color, {this.trail = true});

  /// Bullet colour.
  final Color color;

  /// Draw the fading trail.
  final bool trail;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h / 2;
    final r = h * 0.34;
    final start = trail ? w * 0.42 : w * 0.05;
    if (trail) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          0,
          cy - r * 0.35,
          start + 2,
          cy + r * 0.35,
          Radius.circular(r),
        ),
        Paint()
          ..shader = LinearGradient(
            colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.7)],
          ).createShader(Rect.fromLTWH(0, cy - r, start, r * 2)),
      );
    }
    final shoulder = start + (w - start) * 0.45;
    final body = Path()
      ..moveTo(start, cy - r)
      ..lineTo(shoulder, cy - r)
      ..cubicTo(
        shoulder + (w - shoulder) * 0.45,
        cy - r,
        w - (w - shoulder) * 0.2,
        cy - r * 0.25,
        w,
        cy,
      )
      ..cubicTo(
        w - (w - shoulder) * 0.2,
        cy + r * 0.25,
        shoulder + (w - shoulder) * 0.45,
        cy + r,
        shoulder,
        cy + r,
      )
      ..lineTo(start, cy + r)
      ..close();
    canvas
      ..drawPath(
        body,
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.18),
      )
      ..drawPath(
        body,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Palette.hot(color, 0.55),
              color,
              Color.lerp(color, Palette.night, 0.6)!,
            ],
          ).createShader(Rect.fromLTRB(start, cy - r, w, cy + r)),
      )
      // Casing band near the back.
      ..drawRect(
        Rect.fromLTRB(
          start + (shoulder - start) * 0.18,
          cy - r,
          start + (shoulder - start) * 0.3,
          cy + r,
        ),
        Paint()..color = Palette.night.withValues(alpha: 0.55),
      )
      ..drawPath(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (h * 0.06).clamp(1, 3)
          ..color = Palette.hot(color),
      );
  }

  @override
  bool shouldRepaint(BulletIconPainter old) =>
      old.color != color || old.trail != trail;
}
