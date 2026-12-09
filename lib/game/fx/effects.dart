import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/rng.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

/// Shapes a particle can be drawn as.
abstract final class _Shape {
  static const int dot = 0;
  static const int shard = 1;
  static const int spark = 2;
  static const int limb = 3;
  static const int head = 4;
}

/// Pooled world-space effects: particles, shards, ragdoll limbs, rings and
/// floating score popups. Fixed arrays and pre-built colour fades, so
/// drawing allocates no colours; a popup's text is laid out once, the first
/// time it is seen, in a small bounded cache.
class Effects extends Component with HasGameReference<CurveShotGame> {
  /// Creates the effects layer.
  new() : super(priority: 28);

  static const int _cap = 700;
  static const int _ringCap = 24;
  static const int _popCap = 24;

  // Particles.
  final Float64List _x = Float64List(_cap);
  final Float64List _y = Float64List(_cap);
  final Float64List _vx = Float64List(_cap);
  final Float64List _vy = Float64List(_cap);
  final Float64List _life = Float64List(_cap);
  final Float64List _max = Float64List(_cap);
  final Float64List _size = Float64List(_cap);
  final Float64List _rot = Float64List(_cap);
  final Float64List _spin = Float64List(_cap);
  final Float64List _grav = Float64List(_cap);
  final List<List<Color>> _fade = List.filled(_cap, const []);
  final Int8List _shape = Int8List(_cap);
  int _next = 0;

  // Rings.
  final Float64List _rx = Float64List(_ringCap);
  final Float64List _ry = Float64List(_ringCap);
  final Float64List _rAge = Float64List(_ringCap);
  final Float64List _rMax = Float64List(_ringCap);
  final Float64List _rRadius = Float64List(_ringCap);
  final List<List<Color>> _rFade = List.filled(_ringCap, const []);
  int _rNext = 0;

  // Popups.
  final Float64List _px = Float64List(_popCap);
  final Float64List _py = Float64List(_popCap);
  final Float64List _pLife = Float64List(_popCap);
  final List<TextPainter?> _pText = List.filled(_popCap, null);
  final List<bool> _pBad = List.filled(_popCap, false);
  int _pNext = 0;
  final Map<String, TextPainter> _textCache = {};

  /// Most popup texts kept laid out. Scores make many distinct strings over
  /// a long run; past this the cache starts over.
  static const int _textCacheCap = 64;

  /// How many popup texts are laid out and kept right now.
  @visibleForTesting
  int get cachedTexts => _textCache.length;

  /// Steps in a colour's fade, from clear to full.
  static const int _fadeSteps = 32;

  /// Each colour's fade, built the first time it is spawned. Effects use a
  /// handful of colours, so this stays small.
  final Map<int, List<Color>> _fades = {};

  List<Color> _fadeFor(Color color) =>
      _fades[color.toARGB32()] ??= List.unmodifiable([
        for (var k = 0; k < _fadeSteps; k++)
          color.withValues(alpha: k / (_fadeSteps - 1)),
      ]);

  /// The colour in [fade] at [alpha] (0 to 1).
  static Color _at(List<Color> fade, double alpha) =>
      fade[(alpha.clamp(0.0, 1.0) * (_fadeSteps - 1)).round()];

  final SeededRng _rng = SeededRng(0xF00D);
  final Paint _paint = Paint()..blendMode = BlendMode.plus;
  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  /// Particle count multiplier (lower on Low quality).
  double get _amount => game.highQuality ? 1 : 0.45;

  // ---------------------------------------------------------------------------
  // Spawning
  // ---------------------------------------------------------------------------

  void _spawn({
    required double x,
    required double y,
    required double vx,
    required double vy,
    required double life,
    required double size,
    required Color color,
    required int shape,
    double spin = 0,
    double gravity = 900,
  }) {
    final i = _next;
    _next = (_next + 1) % _cap;
    _x[i] = x;
    _y[i] = y;
    _vx[i] = vx;
    _vy[i] = vy;
    _life[i] = life;
    _max[i] = life;
    _size[i] = size;
    _rot[i] = _rng.range(0, math.pi * 2);
    _spin[i] = spin;
    _grav[i] = gravity;
    _fade[i] = _fadeFor(color);
    _shape[i] = shape;
  }

  /// A round burst of glowing dots.
  void burst(
    double x,
    double y,
    Color color, {
    int count = 26,
    double speed = 420,
  }) {
    final n = (count * _amount).round();
    for (var i = 0; i < n; i++) {
      final a = _rng.range(0, math.pi * 2);
      final s = _rng.range(speed * 0.3, speed);
      _spawn(
        x: x,
        y: y,
        vx: math.cos(a) * s,
        vy: math.sin(a) * s,
        life: _rng.range(0.3, 0.6),
        size: _rng.range(2, 4.5),
        color: color,
        shape: _Shape.dot,
        gravity: 300,
      );
    }
  }

  /// Flying shards (wood splinters, glass, metal).
  void shatter(
    double x,
    double y,
    Color color, {
    int count = 16,
    double size = 8,
    double pushX = 300,
  }) {
    final n = (count * _amount).round();
    for (var i = 0; i < n; i++) {
      final a = _rng.range(0, math.pi * 2);
      final s = _rng.range(120, 520);
      _spawn(
        x: x + _rng.range(-10, 10),
        y: y + _rng.range(-10, 10),
        vx: math.cos(a) * s + pushX,
        vy: math.sin(a) * s,
        life: _rng.range(0.45, 0.8),
        size: _rng.range(size * 0.5, size),
        color: color,
        shape: _Shape.shard,
        spin: _rng.range(-14, 14),
        gravity: 1100,
      );
    }
  }

  /// A glass pane bursting: a bright crack flash, then many cyan and
  /// white shards from along the whole pane, flung forward by the bullet,
  /// spinning and glinting as they fall, plus a spray of tiny glitter.
  void glassBreak(
    double x,
    double y, {
    required double pushX,
    double height = 100,
  }) {
    ring(x, y, Palette.white, radius: 46, life: 0.16);
    ring(x, y, Palette.cyan, radius: 96, life: 0.32);
    final n = (40 * _amount).round();
    for (var i = 0; i < n; i++) {
      // Big shards first, then smaller ones.
      final big = i < n ~/ 3;
      _spawn(
        x: x + _rng.range(-6, 6),
        y: y + _rng.range(-height / 2, height / 2),
        vx: pushX * _rng.range(0.35, 1.05) + _rng.range(-180, 180),
        vy: _rng.range(-320, 160),
        life: _rng.range(0.55, 1.05),
        size: big ? _rng.range(9, 15) : _rng.range(4, 8),
        color: i % 3 == 0 ? Palette.white : Palette.cyan,
        shape: _Shape.shard,
        spin: _rng.range(-18, 18),
        gravity: 1250,
      );
    }
    final glitter = (22 * _amount).round();
    for (var i = 0; i < glitter; i++) {
      final a = _rng.range(0, math.pi * 2);
      final s = _rng.range(150, 650);
      _spawn(
        x: x,
        y: y + _rng.range(-height / 3, height / 3),
        vx: math.cos(a) * s + pushX * 0.5,
        vy: math.sin(a) * s,
        life: _rng.range(0.25, 0.5),
        size: _rng.range(1.5, 3),
        color: Palette.white,
        shape: _Shape.dot,
        gravity: 500,
      );
    }
  }

  /// A stickman breaking into spinning limbs that fade over 0.6 s.
  void ragdoll(
    double x,
    double y,
    Color color, {
    required bool ceiling,
    required double pushX,
  }) {
    final up = ceiling ? 1.0 : -1.0;
    for (var i = 0; i < 5; i++) {
      _spawn(
        x: x + _rng.range(-8, 8),
        y: y + _rng.range(-20, 20),
        vx: pushX * _rng.range(0.4, 1.1) + _rng.range(-140, 140),
        vy: up * _rng.range(200, 520),
        life: 0.6,
        size: i < 2 ? 26 : 20,
        color: color,
        shape: _Shape.limb,
        spin: _rng.range(-16, 16),
        gravity: -up * 1400,
      );
    }
    _spawn(
      x: x,
      y: y + up * 28,
      vx: pushX * 0.9,
      vy: up * 480,
      life: 0.6,
      size: 9,
      color: color,
      shape: _Shape.head,
      spin: _rng.range(-8, 8),
      gravity: -up * 1400,
    );
    burst(x, y, color, count: 22, speed: 360);
  }

  /// Sparks along the floor or ceiling.
  void sparks(double x, double y, Color color, {int count = 12}) {
    final n = (count * _amount).round();
    for (var i = 0; i < n; i++) {
      final a = _rng.range(0, math.pi * 2);
      final s = _rng.range(200, 700);
      _spawn(
        x: x,
        y: y,
        vx: math.cos(a) * s,
        vy: math.sin(a) * s,
        life: _rng.range(0.2, 0.4),
        size: _rng.range(6, 14),
        color: color,
        shape: _Shape.spark,
        gravity: 600,
      );
    }
  }

  /// An expanding ring (flip pulse, target burst).
  void ring(
    double x,
    double y,
    Color color, {
    double radius = 70,
    double life = 0.35,
  }) {
    final i = _rNext;
    _rNext = (_rNext + 1) % _ringCap;
    _rx[i] = x;
    _ry[i] = y;
    _rAge[i] = 0;
    _rMax[i] = life;
    _rRadius[i] = radius;
    _rFade[i] = _fadeFor(color);
  }

  /// A floating score popup. Bad news is red and shakes; good news pops and
  /// rises.
  void popup(double x, double y, String text, {required bool bad}) {
    final key = '$text|$bad';
    if (!_textCache.containsKey(key) && _textCache.length >= _textCacheCap) {
      _clearText();
    }
    final painter = _textCache[key] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Orbitron',
          fontSize: bad ? 34 : 38,
          fontWeight: FontWeight.w900,
          color: bad ? Palette.danger : Palette.gold,
          shadows: [
            Shadow(
              color: (bad ? Palette.danger : Palette.orange).withValues(
                alpha: 0.8,
              ),
              blurRadius: 12,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final i = _pNext;
    _pNext = (_pNext + 1) % _popCap;
    _px[i] = x;
    _py[i] = y;
    _pLife[i] = 0.9;
    _pText[i] = painter;
    _pBad[i] = bad;
  }

  void _clearText() {
    // Popups still on screen hold their painter; drop them with it.
    _pLife.fillRange(0, _popCap, 0);
    _pText.fillRange(0, _popCap, null);
    for (final p in _textCache.values) {
      p.dispose();
    }
    _textCache.clear();
  }

  @override
  void onRemove() {
    _clearText();
    super.onRemove();
  }

  /// Removes every effect.
  void clear() {
    _life.fillRange(0, _cap, 0);
    _rAge.fillRange(0, _ringCap, 1000000000);
    _pLife.fillRange(0, _popCap, 0);
  }

  // ---------------------------------------------------------------------------
  // Update and render
  // ---------------------------------------------------------------------------

  @override
  void update(double dt) {
    for (var i = 0; i < _cap; i++) {
      if (_life[i] <= 0) continue;
      _life[i] -= dt;
      _vy[i] += _grav[i] * dt;
      _x[i] += _vx[i] * dt;
      _y[i] += _vy[i] * dt;
      _rot[i] += _spin[i] * dt;
    }
    for (var i = 0; i < _ringCap; i++) {
      _rAge[i] += dt;
    }
    for (var i = 0; i < _popCap; i++) {
      if (_pLife[i] <= 0) continue;
      _pLife[i] -= dt;
      if (!_pBad[i]) _py[i] -= 70 * dt;
    }
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _cap; i++) {
      final life = _life[i];
      if (life <= 0) continue;
      final t = life / _max[i];
      final c = _at(_fade[i], t);
      final x = _x[i];
      final y = _y[i];
      final s = _size[i];
      switch (_shape[i]) {
        case _Shape.dot:
          _paint.color = c;
          canvas.drawCircle(Offset(x, y), s * (0.5 + 0.5 * t), _paint);
        case _Shape.spark:
          _stroke
            ..color = c
            ..strokeWidth = 2.4;
          final len =
              s / math.max(1, math.sqrt(_vx[i] * _vx[i] + _vy[i] * _vy[i]));
          canvas.drawLine(
            Offset(x, y),
            Offset(x - _vx[i] * len, y - _vy[i] * len),
            _stroke,
          );
        case _Shape.shard:
          _paint.color = c;
          canvas
            ..save()
            ..translate(x, y)
            ..rotate(_rot[i])
            ..drawRect(Rect.fromLTWH(-s / 2, -s / 5, s, s / 2.5), _paint)
            ..restore();
        case _Shape.limb:
          _stroke
            ..color = c
            ..strokeWidth = 4.5;
          final dx = math.cos(_rot[i]) * s / 2;
          final dy = math.sin(_rot[i]) * s / 2;
          canvas.drawLine(
            Offset(x - dx, y - dy),
            Offset(x + dx, y + dy),
            _stroke,
          );
        case _Shape.head:
          _stroke
            ..color = c
            ..strokeWidth = 4.5;
          canvas.drawCircle(Offset(x, y), s, _stroke);
      }
    }

    for (var i = 0; i < _ringCap; i++) {
      final age = _rAge[i];
      final max = _rMax[i];
      if (age >= max) continue;
      final t = age / max;
      _stroke
        ..color = _at(_rFade[i], (1 - t) * 0.9)
        ..strokeWidth = 5 * (1 - t) + 1;
      canvas.drawCircle(
        Offset(_rx[i], _ry[i]),
        _rRadius[i] * (0.25 + 0.75 * math.sqrt(t)),
        _stroke,
      );
    }

    for (var i = 0; i < _popCap; i++) {
      final life = _pLife[i];
      final painter = _pText[i];
      if (life <= 0 || painter == null) continue;
      final age = 0.9 - life;
      final scale = _pBad[i]
          ? 1.0
          : (age < 0.12 ? 0.6 + age / 0.12 * 0.6 : 1.2 - math.min(0.2, age));
      final shake = _pBad[i] ? math.sin(age * 60) * 6 * (life / 0.9) : 0.0;
      canvas
        ..save()
        ..translate(_px[i] + shake, _py[i])
        ..scale(scale);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
      // Fade by drawing nothing in the last few frames.
      if (life < 0.08) _pLife[i] = 0;
    }
  }
}
