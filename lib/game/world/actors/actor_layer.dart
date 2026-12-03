import 'dart:math' as math;
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:flame/components.dart';

/// Draws live stickmen and props, procedurally with Canvas.
///
/// Bad and good guys differ by shape as well as colour: bad guys wear a
/// visor, hold a gun and stand wide; good guys raise both arms and have a
/// halo. That keeps them readable in greyscale.
class ActorLayer extends Component with HasGameReference<CurveShotGame> {
  /// Creates the actor renderer.
  new() : super(priority: 18);

  static const Color _badColor = Color(0xFFFF5A3C);
  static const Color _goodColor = Color(0xFF7DF3FF);

  final Paint _limb = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = 4.5;
  final Paint _glowLimb = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 12
    ..blendMode = BlendMode.plus;
  final Paint _fill = Paint();
  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;
  final Paint _thin = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  @override
  void render(Canvas canvas) {
    final t = game.run.time;
    final left = game.viewLeft - 60;
    final right = game.viewLeft + game.viewWidth + 60;
    final hq = game.highQuality;
    for (final chunk in game.run.level.chunks) {
      if (chunk.endX < left || chunk.startX > right) continue;
      for (final a in chunk.actors) {
        if (!a.alive || a.x + a.w < left || a.x > right) continue;
        switch (a.kind) {
          case ActorKind.badGuy:
            _stickman(canvas, a, t, bad: true, glow: hq);
          case ActorKind.goodGuy:
            _stickman(canvas, a, t, bad: false, glow: hq);
          case ActorKind.crate:
            _crate(canvas, a);
          case ActorKind.barrel:
            _barrel(canvas, a);
          case ActorKind.glass:
            _glass(canvas, a);
          case ActorKind.bottles:
            _bottles(canvas, a);
          case ActorKind.target:
            _target(canvas, a, t);
        }
      }
    }
  }

  /// Puts the canvas origin at the actor's feet, with +y pointing up from
  /// the surface it stands on (mirrored for the ceiling).
  void _toFeet(Canvas canvas, Actor a) {
    canvas.save();
    if (a.onCeiling) {
      canvas
        ..translate(a.centerX, a.y)
        ..scale(1, 1);
    } else {
      canvas
        ..translate(a.centerX, a.y + a.h)
        ..scale(1, -1);
    }
  }

  void _stickman(
    Canvas canvas,
    Actor a,
    double t, {
    required bool bad,
    required bool glow,
  }) {
    final color = bad ? _badColor : _goodColor;
    final breathe = math.sin(t * 3 + a.phase) * 1.6;
    final sway = math.sin(t * 1.7 + a.phase) * 2.2;
    _limb.color = color;
    _glowLimb.color = color.withValues(alpha: 0.22);

    _toFeet(canvas, a);
    // y grows away from the surface. Hips at 34, shoulders at 58, head 68.
    final hipX = sway * 0.4;
    const hipY = 34.0;
    final shoulderY = 58 + breathe;
    final headY = 69 + breathe;

    final path = Path();
    if (bad) {
      // Wide aggressive stance.
      path
        ..moveTo(-12, 0)
        ..lineTo(hipX, hipY)
        ..lineTo(12, 0)
        ..moveTo(hipX, hipY)
        ..lineTo(sway * 0.6, shoulderY)
        // Both arms forward holding the gun.
        ..moveTo(sway * 0.6, shoulderY - 2)
        ..lineTo(-12, shoulderY - 8)
        ..moveTo(sway * 0.6, shoulderY - 2)
        ..lineTo(-14, shoulderY - 2);
    } else {
      // Relaxed stance, both arms raised and waving.
      final wave = math.sin(t * 6 + a.phase) * 5;
      path
        ..moveTo(-7, 0)
        ..lineTo(hipX, hipY)
        ..lineTo(7, 0)
        ..moveTo(hipX, hipY)
        ..lineTo(sway * 0.6, shoulderY)
        ..moveTo(sway * 0.6, shoulderY - 2)
        ..lineTo(-12 + wave, shoulderY + 18)
        ..moveTo(sway * 0.6, shoulderY - 2)
        ..lineTo(12 - wave, shoulderY + 18);
    }
    if (glow) canvas.drawPath(path, _glowLimb);
    canvas.drawPath(path, _limb);

    final headX = sway * 0.7;
    _fill.color = Palette.night;
    canvas
      ..drawCircle(Offset(headX, headY), 9, _fill)
      ..drawCircle(Offset(headX, headY), 9, _limb);
    if (bad) {
      // Visor across the face and a gun silhouette in front.
      _fill.color = color;
      canvas
        ..drawRect(Rect.fromLTWH(headX - 10, headY - 1, 13, 5), _fill)
        ..drawRect(Rect.fromLTWH(-28, shoulderY - 9, 16, 5), _fill)
        ..drawRect(Rect.fromLTWH(-17, shoulderY - 13, 4, 6), _fill);
    } else {
      // Halo ring above the head.
      _stroke.color = Palette.white;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(headX, headY + 16),
          width: 18,
          height: 6,
        ),
        _stroke,
      );
    }
    canvas.restore();
  }

  void _crate(Canvas canvas, Actor a) {
    final r = Rect.fromLTWH(a.x, a.y, a.w, a.h);
    _fill.color = const Color(0xFF5A3418);
    _stroke.color = Palette.orange;
    _thin.color = Palette.orange.withValues(alpha: 0.7);
    canvas
      ..drawRect(r, _fill)
      ..drawLine(r.topLeft, r.bottomRight, _thin)
      ..drawLine(r.topRight, r.bottomLeft, _thin)
      ..drawRect(r.deflate(4), _thin)
      ..drawRect(r, _stroke);
  }

  void _barrel(Canvas canvas, Actor a) {
    final r = RRect.fromLTRBR(
      a.x,
      a.y,
      a.x + a.w,
      a.y + a.h,
      const Radius.circular(8),
    );
    _fill.color = const Color(0xFF3B2A5E);
    _stroke.color = Palette.gold;
    _thin.color = Palette.gold.withValues(alpha: 0.7);
    canvas
      ..drawRRect(r, _fill)
      ..drawLine(
        Offset(a.x, a.y + a.h * 0.28),
        Offset(a.x + a.w, a.y + a.h * 0.28),
        _thin,
      )
      ..drawLine(
        Offset(a.x, a.y + a.h * 0.72),
        Offset(a.x + a.w, a.y + a.h * 0.72),
        _thin,
      )
      ..drawRRect(r, _stroke);
  }

  /// A see-through pane in a warm gold frame with two white glints, so it
  /// reads as a breakable prop and never as a hazard-red wall.
  void _glass(Canvas canvas, Actor a) {
    final r = RRect.fromLTRBR(
      a.x,
      a.y,
      a.x + a.w,
      a.y + a.h,
      const Radius.circular(3),
    );
    _fill.color = const Color(0xFF9FF6FF).withValues(alpha: 0.22);
    _stroke.color = Palette.gold;
    _thin.color = Palette.white.withValues(alpha: 0.75);
    canvas
      ..drawRRect(r, _fill)
      ..drawLine(
        Offset(a.x + 4, a.y + a.h * 0.18),
        Offset(a.x + a.w - 4, a.y + a.h * 0.3),
        _thin,
      )
      ..drawLine(
        Offset(a.x + 4, a.y + a.h * 0.36),
        Offset(a.x + a.w - 6, a.y + a.h * 0.44),
        _thin,
      )
      ..drawRRect(r, _stroke);
  }

  void _bottles(Canvas canvas, Actor a) {
    _fill.color = const Color(0xFF1F6B45);
    _stroke.color = const Color(0xFF6BFFB0);
    for (var i = 0; i < 3; i++) {
      final row = i == 2 ? 1 : 0;
      final bx = a.x + 4 + (row == 0 ? i * 16.0 : 8.0);
      final by = a.onCeiling ? a.y + row * 23.0 : a.y + a.h - 23 - row * 23.0;
      final body = RRect.fromLTRBR(
        bx,
        by,
        bx + 12,
        by + 23,
        const Radius.circular(4),
      );
      canvas
        ..drawRRect(body, _fill)
        ..drawRRect(body, _stroke);
    }
  }

  void _target(Canvas canvas, Actor a, double t) {
    final run = game.run;
    a.magnetTo(run.capsuleAX, run.capsuleAY, run.capsuleBX, run.capsuleBY);
    final c = Offset(a.drawX, a.drawY);
    final pulse = 1 + math.sin(t * 5 + a.phase) * 0.04;
    final r = a.w / 2 * pulse;
    _fill.color = Palette.white;
    canvas.drawCircle(c, r, _fill);
    _fill.color = Palette.danger;
    canvas
      ..drawCircle(c, r * 0.72, _fill)
      ..drawCircle(c, r * 0.28, _fill);
    _fill.color = Palette.white;
    canvas.drawCircle(c, r * 0.46, _fill);
    _fill.color = Palette.danger;
    canvas.drawCircle(c, r * 0.2, _fill);
    _stroke.color = Palette.gold;
    canvas.drawCircle(c, r, _stroke);
  }
}
