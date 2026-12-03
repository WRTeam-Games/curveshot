import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show HSVColor;

/// Screen-space parallax backdrop: gradient sky, far grid, two skyline
/// layers, drifting stars and near speed lines that get denser with speed.
/// The palette's hue shifts a little at every distance milestone.
class Background extends Component with HasGameReference<CurveShotGame> {
  /// Creates the backdrop.
  new();

  static const double _gridParallax = 0.25;
  static const double _gridSpacing = 90;
  static const double _skyTile = 2400;
  static const int _buildings = 34;
  static const int _stars = 80;
  static const int _speedLines = 28;

  final Paint _gradient = Paint();
  final Paint _grid = Paint()..strokeWidth = 1;
  final Paint _skyFar = Paint();
  final Paint _skyNear = Paint();
  final Paint _window = Paint();
  final Paint _star = Paint()..blendMode = BlendMode.plus;
  final Paint _line = Paint()
    ..strokeCap = StrokeCap.round
    ..blendMode = BlendMode.plus;
  Size _size = Size.zero;
  int _hueStep = -1;

  final Float64List _farX = Float64List(_buildings);
  final Float64List _farW = Float64List(_buildings);
  final Float64List _farH = Float64List(_buildings);
  final Float64List _nearX = Float64List(_buildings);
  final Float64List _nearW = Float64List(_buildings);
  final Float64List _nearH = Float64List(_buildings);
  final Float64List _starX = Float64List(_stars);
  final Float64List _starY = Float64List(_stars);
  final Float64List _starS = Float64List(_stars);
  final Float64List _lineY = Float64List(_speedLines);
  final Float64List _lineX = Float64List(_speedLines);
  final Float64List _lineLen = Float64List(_speedLines);

  @override
  Future<void> onLoad() async {
    final rng = SeededRng(0xC17E);
    void fill(Float64List xs, Float64List ws, Float64List hs, double maxH) {
      var x = 0.0;
      for (var i = 0; i < _buildings; i++) {
        ws[i] = rng.range(40, 120);
        xs[i] = x;
        hs[i] = rng.range(maxH * 0.3, maxH);
        x = math.min(_skyTile, x + ws[i] + rng.range(0, 30));
      }
    }

    fill(_farX, _farW, _farH, 230);
    fill(_nearX, _nearW, _nearH, 160);
    for (var i = 0; i < _stars; i++) {
      _starX[i] = rng.nextDouble();
      _starY[i] = rng.range(0, 0.75);
      _starS[i] = rng.range(0.6, 1.8);
    }
    for (var i = 0; i < _speedLines; i++) {
      _lineY[i] = rng.range(0.08, 0.92);
      _lineX[i] = rng.nextDouble();
      _lineLen[i] = rng.range(0.05, 0.16);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _size = Size(size.x, size.y);
    _hueStep = -1;
  }

  static Color _shift(Color c, double degrees) {
    final hsv = HSVColor.fromColor(c);
    return hsv.withHue((hsv.hue + degrees) % 360).toColor();
  }

  void _applyPalette(int step) {
    _hueStep = step;
    final shift = (step * 28.0) % 120 - (step == 0 ? 0 : 20);
    final bottom = _shift(Palette.violet, shift);
    _gradient.shader = Gradient.linear(
      Offset.zero,
      Offset(0, _size.height),
      [_shift(Palette.night, shift), _shift(Palette.navy, shift), bottom],
      const [0, 0.55, 1],
    );
    _grid.color = _shift(const Color(0xFF1A0F3A), shift).withValues(alpha: 0.5);
    _skyFar.color = _shift(const Color(0xFF0B0722), shift);
    _skyNear.color = _shift(const Color(0xFF0F0A2C), shift);
    _window.color = _shift(Palette.magenta, shift).withValues(alpha: 0.12);
  }

  @override
  void render(Canvas canvas) {
    if (_size.isEmpty) return;
    final step = game.run.milestones;
    if (step != _hueStep) _applyPalette(step);
    canvas.drawRect(Offset.zero & _size, _gradient);

    final zoom = game.camera.viewfinder.zoom;
    final w = _size.width;
    final h = _size.height;
    final camX = game.viewLeft;
    final hq = game.highQuality;

    _star.color = Palette.white.withValues(alpha: 0.35);
    final starShift = camX * 0.04 * zoom;
    for (var i = 0; i < _stars; i++) {
      final x = (_starX[i] * w * 1.5 - starShift) % (w * 1.5);
      canvas.drawCircle(Offset(x, _starY[i] * h), _starS[i] * zoom, _star);
    }

    final spacing = _gridSpacing * zoom;
    if (spacing >= 4) {
      final shift = (camX * _gridParallax * zoom) % spacing;
      for (var x = -shift; x < w; x += spacing) {
        canvas.drawLine(Offset(x, 0), Offset(x, h), _grid);
      }
      for (var y = spacing * 0.5; y < h; y += spacing) {
        canvas.drawLine(Offset(0, y), Offset(w, y), _grid);
      }
    }

    final floorScreen = GameTuning.floorY / GameTuning.worldHeight * h;
    _skyline(canvas, _farX, _farW, _farH, 0.1, floorScreen, zoom, _skyFar, hq);
    _skyline(
      canvas,
      _nearX,
      _nearW,
      _nearH,
      0.2,
      floorScreen,
      zoom,
      _skyNear,
      false,
    );

    final speed01 =
        ((game.run.speed - GameTuning.startSpeed) /
                (GameTuning.maxSpeed - GameTuning.startSpeed))
            .clamp(0.0, 1.0);
    // Kept sparse, short and faint: at top speed long bright streaks all
    // over the screen read as blur rather than speed.
    final count = (_speedLines * (0.2 + 0.3 * speed01) * (hq ? 1 : 0.5))
        .round();
    _line
      ..color = Palette.cyan.withValues(alpha: 0.08 + 0.06 * speed01)
      ..strokeWidth = 1.5 * zoom;
    final lineShift = camX * 1.4 * zoom;
    for (var i = 0; i < count; i++) {
      final len = _lineLen[i] * w * (0.4 + 0.3 * speed01);
      final span = (w + len) * 2;
      final x = (_lineX[i] * span - lineShift) % span - len;
      final y = _lineY[i] * h;
      canvas.drawLine(Offset(x, y), Offset(x + len, y), _line);
    }
  }

  void _skyline(
    Canvas canvas,
    Float64List xs,
    Float64List ws,
    Float64List hs,
    double parallax,
    double baseY,
    double zoom,
    Paint paint,
    bool windows,
  ) {
    final tile = _skyTile * zoom;
    final shift = (game.viewLeft * parallax * zoom) % tile;
    for (var rep = 0; rep * tile - shift < _size.width; rep++) {
      final ox = rep * tile - shift;
      for (var i = 0; i < _buildings; i++) {
        final x = ox + xs[i] * zoom;
        final bw = ws[i] * zoom;
        if (x + bw < 0 || x > _size.width) continue;
        final bh = hs[i] * zoom;
        canvas.drawRect(Rect.fromLTWH(x, baseY - bh, bw, bh), paint);
        if (!windows) continue;
        for (
          var wy = baseY - bh + 10 * zoom;
          wy < baseY - 8 * zoom;
          wy += 18 * zoom
        ) {
          canvas.drawRect(
            Rect.fromLTWH(
              x + 6 * zoom,
              wy,
              math.max(2, bw - 12 * zoom),
              3 * zoom,
            ),
            _window,
          );
        }
      }
    }
  }
}
