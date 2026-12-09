import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/game/fx/neon.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Draws live stickmen and props, procedurally with Canvas, as neon tubes.
///
/// Bad and good guys differ by shape and motion as well as colour, so they
/// read in greyscale and from a few metres away:
/// - bad guys are red-orange angular robots: zig-zag legs, a wedge torso,
///   a hex head with horns and a glowing visor slit, a gun held forward,
///   and a twitchy, flickering idle;
/// - good guys are warm white and round: soft legs, both hands up, a round
///   head with a smile, a halo and a slow, calm bob.
class ActorLayer extends Component with HasGameReference<CurveShotGame> {
  /// Creates the actor renderer.
  new() : super(priority: 18);

  static const Color _badColor = Palette.enemy;
  static const Color _goodColor = Palette.friend;

  final NeonPen _pen = NeonPen(width: 3.4);
  final NeonPen _boldPen = NeonPen(width: 4.4);

  /// Robots are solid: a red-orange body over the night, so they read as
  /// bold shapes next to the hollow white civilians.
  static final Color _robotBody = Color.alphaBlend(
    _badColor.withValues(alpha: 0.72),
    Palette.night,
  );
  final Paint _solid = Paint()..color = _robotBody;
  final Paint _visor = Paint()..color = Palette.night;
  final Paint _aura = Paint()
    ..color = Palette.friend.withValues(alpha: 0.13)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
  final NeonPen _thinPen = NeonPen(width: 2);
  final Paint _fill = Paint();
  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;
  final Paint _thin = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  final Paint _orbGlow = Paint()
    ..blendMode = BlendMode.plus
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
  final Path _glyph = Path();

  /// A star crack as line segments in unit space: x 0..1 across the
  /// pane, y -1..1 around the crack's centre.
  static const List<double> _crack = [
    0.45, 0, 0, -0.55, //
    0.45, 0, 1, -0.35,
    0.45, 0, 0.1, 0.5,
    0.1, 0.5, 0, 0.62,
    0.45, 0, 0.85, 0.7,
    0.45, 0, 0.55, -0.9,
    0.2, -0.27, 0.62, -0.42,
    0.27, 0.25, 0.68, 0.38,
  ];
  final Paint _crackPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xE6FFFFFF);

  // Character sprites (drawn art). When one fails to load, the hand-drawn
  // neon version is used instead.
  final Images _images = Images(prefix: 'assets/');

  // Prop sprites by kind, with their source rects.
  final Map<ActorKind, Image> _props = {};
  final Map<ActorKind, Rect> _propSrc = {};

  /// A soft neon edge behind each prop sprite, in the prop's own colour,
  /// so the drawn props glow like the rest of the world.
  final Map<ActorKind, Paint> _propGlow = {
    for (final (kind, color) in const [
      (ActorKind.crate, Palette.orange),
      (ActorKind.barrel, Palette.gold),
      (ActorKind.glass, Palette.cyan),
      (ActorKind.bottles, Color(0xFF6BFFB0)),
    ])
      kind: Paint()
        ..colorFilter = ColorFilter.mode(
          color.withValues(alpha: 0.7),
          BlendMode.srcIn,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
        ..blendMode = BlendMode.plus,
  };
  Image? _robotSprite;
  Image? _civilianSprite;
  Rect _robotSrc = Rect.zero;
  Rect _civilianSrc = Rect.zero;
  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;

  /// Sprite height in world units (the hitbox is a little shorter).
  static const double _robotHeight = 102;
  static const double _civilianHeight = 98;

  /// Where along the robot sprite's width its feet are (it faces left,
  /// with the blaster reaching out in front).
  static const double _robotFeetX = 0.58;

  @override
  void onLoad() {
    // Loaded in the background so the game never waits on image decoding;
    // until they arrive (or if they fail), the characters are drawn in code.
    unawaited(_loadSprites());
  }

  Future<void> _loadSprites() async {
    try {
      final robot = await _images.load('characters/robot.png');
      final civilian = await _images.load('characters/civilian.png');
      _robotSrc = Rect.fromLTWH(
        0,
        0,
        robot.width.toDouble(),
        robot.height.toDouble(),
      );
      _civilianSrc = Rect.fromLTWH(
        0,
        0,
        civilian.width.toDouble(),
        civilian.height.toDouble(),
      );
      _robotSprite = robot;
      _civilianSprite = civilian;
      for (final (kind, file) in const [
        (ActorKind.crate, 'crate'),
        (ActorKind.barrel, 'barrel'),
        (ActorKind.bottles, 'bottles'),
      ]) {
        final img = await _images.load('props/$file.png');
        _propSrc[kind] = Rect.fromLTWH(
          0,
          0,
          img.width.toDouble(),
          img.height.toDouble(),
        );
        _props[kind] = img;
      }
    } on Object catch (e) {
      debugPrint('Sprites unavailable, drawing them instead: $e');
    }
  }

  /// Draws a prop sprite sized to the prop's height, standing on the
  /// floor or hanging from the ceiling. False when there is no sprite.
  bool _drawProp(Canvas canvas, Actor a) {
    final img = _props[a.kind];
    final src = _propSrc[a.kind];
    if (img == null || src == null) return false;
    final h = a.h * 1.04;
    final w = h * src.width / src.height;
    canvas.save();
    if (a.onCeiling) {
      canvas
        ..translate(a.centerX, a.y)
        ..scale(1, -1);
    } else {
      canvas.translate(a.centerX, a.y + a.h);
    }
    final dst = Rect.fromLTWH(-w / 2, -h, w, h);
    final glow = _propGlow[a.kind];
    if (glow != null && game.highQuality) {
      canvas.drawImageRect(img, src, dst.inflate(3), glow);
    }
    canvas
      ..drawImageRect(img, src, dst, _spritePaint)
      ..restore();
    return true;
  }

  /// Draws a character sprite standing on its surface: feet on the floor,
  /// or hanging upside down from the ceiling. [squash] scales its height
  /// around the feet and [tilt] leans it (radians) around the feet, so
  /// the feet never leave the surface.
  void _drawSprite(
    Canvas canvas,
    Actor a,
    Image image,
    Rect src,
    double height,
    double feetX, {
    double squash = 1,
    double tilt = 0,
  }) {
    final h = height * squash;
    final w = height * src.width / src.height;
    canvas.save();
    if (a.onCeiling) {
      canvas
        ..translate(a.centerX, a.y)
        ..scale(1, -1);
    } else {
      canvas.translate(a.centerX, a.y + a.h);
    }
    if (tilt != 0) canvas.rotate(tilt);
    final dst = Rect.fromLTWH(-w * feetX, -h, w, h);
    canvas
      ..drawImageRect(image, src, dst, _spritePaint)
      ..restore();
  }

  final Path _body = Path();
  final Path _head = Path();
  final Path _limbs = Path();

  @override
  void render(Canvas canvas) {
    final t = game.run.time;
    final left = game.viewLeft - 60;
    final right = game.viewLeft + game.viewWidth + 60;
    final hq = game.highQuality;
    _pen.highQuality = hq;
    _thinPen.highQuality = hq;
    _boldPen.highQuality = hq;
    for (final chunk in game.run.level.chunks) {
      if (chunk.endX < left || chunk.startX > right) continue;
      for (final a in chunk.actors) {
        if (!a.alive || a.x + a.w < left || a.x > right) continue;
        switch (a.kind) {
          case ActorKind.badGuy:
            _robot(canvas, a, t);
          case ActorKind.goodGuy:
            _civilian(canvas, a, t);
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
          case ActorKind.shield:
            _shieldOrb(canvas, a, t, glow: hq);
        }
      }
    }
  }

  /// Puts the canvas origin at the actor's feet, with +y pointing up from
  /// the surface it stands on (mirrored for the ceiling).
  void _toFeet(Canvas canvas, Actor a) {
    canvas.save();
    if (a.onCeiling) {
      canvas.translate(a.centerX, a.y);
    } else {
      canvas
        ..translate(a.centerX, a.y + a.h)
        ..scale(1, -1);
    }
  }

  /// The bad guy: an angular red-orange robot facing the bullet (left).
  void _robot(Canvas canvas, Actor a, double t) {
    final sprite = _robotSprite;
    if (sprite != null) {
      // Heavy, steady idle: feet planted, a slow mechanical "breath"
      // (a tiny smooth height change) and a slight lean around the feet.
      final breath = 1 + 0.012 * math.sin(t * 2.4 + a.phase);
      final lean = 0.018 * math.sin(t * 1.1 + a.phase * 1.7);
      _drawSprite(
        canvas,
        a,
        sprite,
        _robotSrc,
        _robotHeight,
        _robotFeetX,
        squash: breath,
        tilt: lean,
      );
      return;
    }
    // Twitchy idle: a quick stepped jitter rather than a smooth sway.
    final tick = (t * 14 + a.phase * 7).floor();
    final jx = ((tick * 7919) % 5 - 2) * 0.45;
    final breathe = math.sin(t * 5 + a.phase) * 1.2;
    // The visor flickers off for a moment now and then.
    final flicker = (tick + a.phase.floor()) % 23 == 0 ? 0.35 : 1.0;

    _toFeet(canvas, a);
    canvas.translate(jx, 0);
    const hipY = 30.0;
    final shoulderY = 56 + breathe;
    final headY = 66 + breathe;

    // Zig-zag legs with knees, wide stance.
    _limbs
      ..reset()
      ..moveTo(-14, 0)
      ..lineTo(-8, 15)
      ..lineTo(-4, hipY)
      ..moveTo(14, 0)
      ..lineTo(9, 15)
      ..lineTo(4, hipY)
      // Gun arm reaching forward from the front shoulder.
      ..moveTo(-8, shoulderY - 2)
      ..lineTo(-15, shoulderY - 10)
      ..lineTo(-22, shoulderY - 7);
    // Wedge torso, wide at the shoulders.
    _body
      ..reset()
      ..moveTo(-5, hipY)
      ..lineTo(5, hipY)
      ..lineTo(12, shoulderY)
      ..lineTo(-12, shoulderY)
      ..close();
    // Hex head with two horns.
    _head
      ..reset()
      ..moveTo(-8, headY - 6)
      ..lineTo(8, headY - 6)
      ..lineTo(11, headY + 2)
      ..lineTo(7, headY + 10)
      ..lineTo(-7, headY + 10)
      ..lineTo(-11, headY + 2)
      ..close()
      ..moveTo(-6, headY + 10)
      ..lineTo(-11, headY + 17)
      ..moveTo(6, headY + 10)
      ..lineTo(11, headY + 17);

    // Solid body and head, bold outline.
    canvas
      ..drawPath(_body, _solid)
      ..drawPath(_head, _solid);
    _boldPen
      ..color(_badColor)
      ..path(canvas, _limbs)
      ..path(canvas, _body)
      ..path(canvas, _head);
    // Gun: a short barrel in front of the hand.
    _thinPen
      ..color(_badColor)
      ..rect(canvas, Rect.fromLTRB(-34, shoulderY - 10, -20, shoulderY - 4));
    // Dark visor band with a white-hot slit, readable on the solid head.
    canvas.drawRect(Rect.fromLTRB(-10, headY + 0.5, 5, headY + 5.5), _visor);
    _thinPen
      ..color(Palette.gold, glow: flicker * 1.4)
      ..line(canvas, Offset(-8, headY + 3), Offset(3, headY + 3));
    canvas.restore();
  }

  /// The good guy: a round warm-white civilian, hands up, with a halo.
  void _civilian(Canvas canvas, Actor a, double t) {
    final sprite = _civilianSprite;
    if (sprite != null) {
      // Calm idle: feet planted, slow breathing and a gentle sway, a
      // little quicker than the robot's, like someone nervously waving.
      final breath = 1 + 0.015 * math.sin(t * 2 + a.phase);
      final sway = 0.03 * math.sin(t * 1.6 + a.phase * 1.3);
      _drawSprite(
        canvas,
        a,
        sprite,
        _civilianSrc,
        _civilianHeight,
        0.5,
        squash: breath,
        tilt: sway,
      );
      return;
    }
    final bob = math.sin(t * 2.2 + a.phase) * 2;
    final wave = math.sin(t * 3 + a.phase) * 4;

    _toFeet(canvas, a);
    const hipY = 32.0;
    final shoulderY = 56 + bob;
    final headY = 68 + bob;
    // A calm white glow around the whole figure: "protected".
    canvas.drawOval(Rect.fromLTRB(-24, -4, 24, headY + 26), _aura);

    // Soft rounded legs, torso and both arms raised.
    _limbs
      ..reset()
      ..moveTo(-8, 0)
      ..quadraticBezierTo(-6, 18, 0, hipY)
      ..quadraticBezierTo(6, 18, 8, 0)
      ..moveTo(0, hipY)
      ..lineTo(0, shoulderY)
      ..moveTo(0, shoulderY - 3)
      ..quadraticBezierTo(-12, shoulderY, -13 + wave, shoulderY + 18)
      ..moveTo(0, shoulderY - 3)
      ..quadraticBezierTo(12, shoulderY, 13 - wave, shoulderY + 18);
    _pen
      ..color(_goodColor, glow: 0.75)
      ..path(canvas, _limbs);
    // Open hands.
    _pen
      ..circle(canvas, Offset(-13 + wave, shoulderY + 20), 2.2)
      ..circle(canvas, Offset(13 - wave, shoulderY + 20), 2.2);

    final head = Offset(0, headY);
    _fill.color = Palette.night;
    canvas.drawCircle(head, 10, _fill);
    _pen.circle(canvas, head, 10);
    // A small smile and two eyes (drawn in feet space: +y is up).
    _thinPen
      ..color(_goodColor, glow: 0.6)
      ..arc(
        canvas,
        Rect.fromCircle(center: Offset(0, headY + 1), radius: 5),
        math.pi * 1.2,
        math.pi * 0.6,
      );
    _fill.color = _goodColor;
    canvas
      ..drawCircle(Offset(-3.5, headY + 2.5), 1.4, _fill)
      ..drawCircle(Offset(3.5, headY + 2.5), 1.4, _fill);
    // Halo floating above the head.
    _pen
      ..color(Palette.friend, glow: 1.2)
      ..arc(
        canvas,
        Rect.fromCenter(center: Offset(0, headY + 19), width: 28, height: 9),
        0,
        math.pi * 2,
      );
    canvas.restore();
  }

  // Props are neutral: dark bodies with a calm neon outline in a warm
  // colour, so they never look like a pink hazard or a red-orange enemy.

  void _crate(Canvas canvas, Actor a) {
    if (_drawProp(canvas, a)) return;
    final r = Rect.fromLTWH(a.x, a.y, a.w, a.h);
    _fill.color = const Color(0xFF1A1030);
    _thin.color = Palette.orange.withValues(alpha: 0.55);
    canvas
      ..drawRect(r, _fill)
      ..drawLine(r.topLeft, r.bottomRight, _thin)
      ..drawLine(r.topRight, r.bottomLeft, _thin)
      ..drawRect(r.deflate(5), _thin);
    _thinPen
      ..color(Palette.orange, glow: 0.7)
      ..rect(canvas, r);
  }

  void _barrel(Canvas canvas, Actor a) {
    if (_drawProp(canvas, a)) return;
    final r = RRect.fromLTRBR(
      a.x,
      a.y,
      a.x + a.w,
      a.y + a.h,
      const Radius.circular(8),
    );
    _fill.color = const Color(0xFF16122E);
    _thin.color = Palette.gold.withValues(alpha: 0.6);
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
      );
    _glyph
      ..reset()
      ..addRRect(r);
    _thinPen
      ..color(Palette.gold, glow: 0.7)
      ..path(canvas, _glyph);
  }

  /// A see-through pane with two white glints, so it reads as a breakable
  /// prop and never as a pink wall.
  /// A thin, see-through glass pane that already has a star crack in it,
  /// so it reads as "breakable" at a glance: a faint cyan tint, a thin
  /// neon edge, white glints, and crack lines spreading from one point.
  void _glass(Canvas canvas, Actor a) {
    final r = Rect.fromLTWH(a.x, a.y, a.w, a.h);
    final shimmer = 0.5 + 0.5 * math.sin(game.run.time * 3 + a.phase);
    _fill.color = Palette.cyan.withValues(alpha: 0.16 + 0.06 * shimmer);
    canvas.drawRect(r, _fill);
    // Glints: two diagonal streaks near the top.
    _thin.color = Palette.white.withValues(alpha: 0.55 + 0.25 * shimmer);
    canvas
      ..drawLine(
        Offset(a.x + 3, a.y + a.h * 0.12),
        Offset(a.x + a.w - 3, a.y + a.h * 0.2),
        _thin,
      )
      ..drawLine(
        Offset(a.x + 3, a.y + a.h * 0.22),
        Offset(a.x + a.w - 5, a.y + a.h * 0.27),
        _thin,
      );
    // A star crack below the middle of the pane.
    final cy = a.y + a.h * 0.58;
    final sy = a.h * 0.42;
    for (var k = 0; k < _crack.length; k += 4) {
      canvas.drawLine(
        Offset(a.x + _crack[k] * a.w, cy + _crack[k + 1] * sy),
        Offset(a.x + _crack[k + 2] * a.w, cy + _crack[k + 3] * sy),
        _crackPaint,
      );
    }
    _thinPen
      ..color(Palette.cyan, glow: 0.8)
      ..rect(canvas, r);
  }

  void _bottles(Canvas canvas, Actor a) {
    if (_drawProp(canvas, a)) return;
    _fill.color = const Color(0xFF0E2A24);
    _thinPen.color(const Color(0xFF6BFFB0), glow: 0.6);
    for (var i = 0; i < 3; i++) {
      final row = i == 2 ? 1 : 0;
      final bx = a.x + 4 + (row == 0 ? i * 16.0 : 8.0);
      final by = a.onCeiling ? a.y + row * 23.0 : a.y + a.h - 23 - row * 23.0;
      final body = Rect.fromLTRB(bx, by, bx + 12, by + 23);
      canvas.drawRect(body, _fill);
      _thinPen.rect(canvas, body);
    }
  }

  /// A gold ring board with a bullseye and a crosshair that turns, so it
  /// reads as "aim here" and never as a hazard.
  void _target(Canvas canvas, Actor a, double t) {
    final c = Offset(a.centerX, a.centerY);
    final pulse = 1 + math.sin(t * 5 + a.phase) * 0.05;
    final r = a.w / 2 * pulse;
    _fill.color = Palette.night.withValues(alpha: 0.85);
    canvas.drawCircle(c, r, _fill);
    _pen
      ..color(Palette.target, glow: 1.1)
      ..circle(canvas, c, r);
    _thinPen
      ..color(Palette.target)
      ..circle(canvas, c, r * 0.6);
    _pen
      ..color(Palette.magenta)
      ..fillCircle(canvas, c, r * 0.2)
      ..circle(canvas, c, r * 0.2);
    // Four crosshair ticks crossing the outer ring, turning slowly.
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(t * 1.4 + a.phase);
    _thinPen.color(Palette.white, glow: 0.8);
    for (var i = 0; i < 4; i++) {
      _thinPen.line(canvas, Offset(r * 0.72, 0), Offset(r * 1.3, 0));
      canvas.rotate(math.pi / 2);
    }
    canvas.restore();
  }

  /// A cyan and white orb with a shield glyph, gently pulsing, so it never
  /// reads as a red and white target board.
  void _shieldOrb(Canvas canvas, Actor a, double t, {required bool glow}) {
    final cx = a.centerX;
    final cy = a.centerY;
    final c = Offset(cx, cy);
    final wave = math.sin(t * 4 + a.phase);
    final r = a.w / 2 * (1 + wave * 0.06);
    if (glow) {
      _orbGlow.color = Palette.cyan.withValues(alpha: 0.16 + wave * 0.06);
      canvas.drawCircle(c, r * 1.55, _orbGlow);
    }
    _fill.color = Palette.navy;
    canvas.drawCircle(c, r, _fill);
    _pen
      ..color(Palette.cyan)
      ..circle(canvas, c, r);
    _thin.color = Palette.white.withValues(alpha: 0.6);
    canvas.drawCircle(c, r * 0.8, _thin);

    // Shield glyph: flat top, curved sides meeting in a point.
    final g = r * 0.5;
    _glyph
      ..reset()
      ..moveTo(cx - g, cy - g * 0.9)
      ..lineTo(cx + g, cy - g * 0.9)
      ..quadraticBezierTo(cx + g, cy + g * 0.5, cx, cy + g * 1.1)
      ..quadraticBezierTo(cx - g, cy + g * 0.5, cx - g, cy - g * 0.9)
      ..close();
    _fill.color = Palette.cyan.withValues(alpha: 0.85);
    _stroke.color = Palette.white;
    canvas
      ..drawPath(_glyph, _fill)
      ..drawPath(_glyph, _stroke)
      ..drawLine(Offset(cx, cy - g * 0.55), Offset(cx, cy + g * 0.65), _stroke);
  }
}
