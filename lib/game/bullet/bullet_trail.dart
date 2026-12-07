import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';

/// The signature tapering ribbon behind the bullet.
///
/// Samples the bullet position every few fixed steps into a ring buffer and
/// draws two additive triangle strips (a wide colour glow and a thin white
/// core). All buffers are allocated once.
class BulletTrail extends Component with HasGameReference<CurveShotGame> {
  /// Creates the trail renderer.
  new() : super(priority: 20);

  static const int _capacity = GameTuning.trailSamples;

  // Ring buffer of sampled points.
  final Float64List _xs = Float64List(_capacity);
  final Float64List _ys = Float64List(_capacity);
  int _head = 0;
  int _count = 0;
  int _stepCounter = 0;

  // Ordered points (oldest first) plus the live head, rebuilt each frame.
  final Float64List _px = Float64List(_capacity + 1);
  final Float64List _py = Float64List(_capacity + 1);

  // Strip buffers: two vertices per point.
  final Float32List _glowPos = Float32List((_capacity + 1) * 4);
  final Int32List _glowCol = Int32List((_capacity + 1) * 2);
  final Float32List _corePos = Float32List((_capacity + 1) * 4);
  final Int32List _coreCol = Int32List((_capacity + 1) * 2);

  final Paint _paint = Paint()..blendMode = BlendMode.plus;
  Color _head0 = Palette.cyan;
  Color _tail0 = Palette.magenta;

  @override
  void onMount() {
    super.onMount();
    game.stepListeners.add(_onStep);
    reset();
  }

  @override
  void onRemove() {
    game.stepListeners.remove(_onStep);
    super.onRemove();
  }

  /// Clears the trail.
  void reset() {
    _count = 0;
    _head = 0;
    _stepCounter = 0;
  }

  void _onStep(double dt) {
    if (game.run.frozen) return;
    _stepCounter++;
    if (_stepCounter < GameTuning.trailSampleEvery) return;
    _stepCounter = 0;
    final b = game.run.bullet;
    _xs[_head] = b.x;
    _ys[_head] = b.y;
    _head = (_head + 1) % _capacity;
    if (_count < _capacity) _count++;
  }

  @override
  void render(Canvas canvas) {
    if (_count < 2) return;
    final b = game.run.bullet;
    final alpha = game.alpha;

    // Gather oldest -> newest, then the interpolated bullet tail.
    final start = (_head - _count + _capacity) % _capacity;
    for (var i = 0; i < _count; i++) {
      final idx = (start + i) % _capacity;
      _px[i] = _xs[idx];
      _py[i] = _ys[idx];
    }
    final n = _count + 1;
    final angle = b.renderAngle(alpha);
    // Attach the ribbon to the back of the casing.
    const tailOffset = GameTuning.bulletHalfLength + GameTuning.bulletRadius;
    _px[_count] = b.renderX(alpha) - math.cos(angle) * tailOffset;
    _py[_count] = b.renderY(alpha) - math.sin(angle) * tailOffset;

    _head0 = game.bulletColor;
    _tail0 = game.trailTailColor;
    _buildStrip(n, GameTuning.trailWidth, _glowPos, _glowCol, glow: true);
    _buildStrip(n, GameTuning.trailWidth * 0.32, _corePos, _coreCol);

    final used = n * 4;
    final colors = n * 2;
    canvas
      ..drawVertices(
        Vertices.raw(
          VertexMode.triangleStrip,
          Float32List.sublistView(_glowPos, 0, used),
          colors: Int32List.sublistView(_glowCol, 0, colors),
        ),
        BlendMode.dst,
        _paint,
      )
      ..drawVertices(
        Vertices.raw(
          VertexMode.triangleStrip,
          Float32List.sublistView(_corePos, 0, used),
          colors: Int32List.sublistView(_coreCol, 0, colors),
        ),
        BlendMode.dst,
        _paint,
      );
  }

  void _buildStrip(
    int n,
    double maxWidth,
    Float32List pos,
    Int32List col, {
    bool glow = false,
  }) {
    for (var i = 0; i < n; i++) {
      final prev = i == 0 ? 0 : i - 1;
      final next = i == n - 1 ? n - 1 : i + 1;
      var dx = _px[next] - _px[prev];
      var dy = _py[next] - _py[prev];
      final len = math.sqrt(dx * dx + dy * dy);
      if (len > 1e-6) {
        dx /= len;
        dy /= len;
      } else {
        dx = 1;
        dy = 0;
      }
      // t: 0 at the oldest point, 1 at the bullet.
      final t = i / (n - 1);
      final half = maxWidth * 0.5 * (0.15 + 0.85 * t);
      final nx = -dy * half;
      final ny = dx * half;
      final o = i * 4;
      pos[o] = _px[i] + nx;
      pos[o + 1] = _py[i] + ny;
      pos[o + 2] = _px[i] - nx;
      pos[o + 3] = _py[i] - ny;

      final a = t * t;
      final int color;
      if (glow) {
        // The tail colour fading into the bullet's own colour near it.
        color = _mix(_tail0, _head0, t, a * 0.85);
      } else {
        color = _mix(Palette.white, Palette.white, t, a);
      }
      col[i * 2] = color;
      col[i * 2 + 1] = color;
    }
  }

  static int _mix(Color a, Color b, double t, double alpha) {
    final r = (a.r + (b.r - a.r) * t) * 255;
    final g = (a.g + (b.g - a.g) * t) * 255;
    final bl = (a.b + (b.b - a.b) * t) * 255;
    final al = (alpha.clamp(0.0, 1.0)) * 255;
    return (al.round() << 24) |
        (r.round() << 16) |
        (g.round() << 8) |
        bl.round();
  }
}
