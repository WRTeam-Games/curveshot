import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show HSVColor;

/// Screen-space synthwave backdrop: a night sky, stars, a striped sun, two
/// skyline layers, a perspective grid floor scrolling toward the horizon,
/// and near speed lines that get denser with speed.
///
/// It is kept dim and cool (blue and violet only). Pink means "this hurts"
/// in play, so the backdrop never uses it, and nothing here is bright
/// enough to be mistaken for something to hit or dodge. The hue drifts a
/// little at every distance milestone, but only within the cool range.
class Background extends Component with HasGameReference<CurveShotGame> {
  /// Creates the backdrop.
  new();

  static const double _gridParallax = 0.25;
  static const double _gridSpacing = 90;
  static const double _skyTile = 2400;
  static const int _buildings = 34;
  static const int _stars = 80;
  static const int _speedLines = 28;
  static const double _horizonFrac = 0.64;
  static const int _floorLines = 22;

  final Paint _gradient = Paint();
  final Paint _grid = Paint()..strokeWidth = 1;
  final Paint _skyFar = Paint();
  final Paint _skyNear = Paint();
  final Paint _window = Paint();
  final Paint _roof = Paint()
    ..strokeWidth = 1.5
    ..blendMode = BlendMode.plus;
  final Paint _sun = Paint();
  final Paint _sunGlow = Paint()
    ..blendMode = BlendMode.plus
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);
  final Paint _horizon = Paint()..blendMode = BlendMode.plus;
  final Paint _plain = Paint()..filterQuality = FilterQuality.low;
  final Paint _floorGrid = Paint()
    ..strokeWidth = 1.2
    ..blendMode = BlendMode.plus;
  final Paint _star = Paint()..blendMode = BlendMode.plus;
  final Paint _line = Paint()
    ..strokeCap = StrokeCap.round
    ..blendMode = BlendMode.plus;
  Size _size = Size.zero;
  int _hueStep = -1;

  /// The striped sun and its soft glow, drawn once into an image: the glow
  /// is a wide blur, far too costly to redraw every frame for something
  /// that never moves. Remade when the palette, size or quality changes.
  Image? _sunImage;
  Offset _sunAt = Offset.zero;
  bool? _sunHq;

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

  @override
  void onRemove() {
    _sunImage?.dispose();
    _sunImage = null;
    super.onRemove();
  }

  /// Bakes the sun for the current palette into [_sunImage].
  void _bakeSun(bool hq) {
    _sunHq = hq;
    final h = _size.height;
    final horizonY = h * _horizonFrac;
    final sunR = h * 0.26;
    final sunC = Offset(_size.width * 0.72, horizonY - sunR * 0.55);
    // Room for the glow's blur around the disc.
    final reach = sunR * 1.1 + 120;
    final box = Rect.fromCircle(center: sunC, radius: reach);
    final recorder = PictureRecorder();
    final c = Canvas(recorder)..translate(-box.left, -box.top);
    if (hq) c.drawCircle(sunC, sunR * 1.1, _sunGlow);
    c
      ..save()
      ..clipRect(Rect.fromLTRB(box.left, box.top, box.right, horizonY))
      ..drawCircle(sunC, sunR, _sun);
    // Dark slits across the lower half of the sun.
    for (var i = 0; i < 6; i++) {
      final y = sunC.dy + sunR * (0.05 + i * 0.12);
      final th = sunR * (0.02 + i * 0.013);
      c.drawRect(Rect.fromLTRB(box.left, y, box.right, y + th), _skyNear);
    }
    c.restore();
    final picture = recorder.endRecording();
    _sunImage?.dispose();
    _sunImage = picture.toImageSync(
      box.width.ceil().clamp(1, 4096),
      box.height.ceil().clamp(1, 4096),
    );
    picture.dispose();
    _sunAt = box.topLeft;
  }

  static Color _shift(Color c, double degrees) {
    final hsv = HSVColor.fromColor(c);
    return hsv.withHue((hsv.hue + degrees) % 360).toColor();
  }

  void _applyPalette(int step) {
    _hueStep = step;
    // A small drift per milestone, never far enough to reach pink.
    const drifts = [0.0, 14.0, -12.0, 22.0, -20.0, 8.0];
    final shift = drifts[step % drifts.length];
    final bottom = _shift(Palette.violet, shift);
    _gradient.shader = Gradient.linear(
      Offset.zero,
      Offset(0, _size.height),
      [_shift(Palette.night, shift), _shift(Palette.navy, shift), bottom],
      const [0, 0.55, 1],
    );
    _grid.color = _shift(
      const Color(0xFF14204A),
      shift,
    ).withValues(alpha: 0.35);
    _skyFar.color = _shift(const Color(0xFF0A0A26), shift);
    _skyNear.color = _shift(const Color(0xFF080820), shift);
    _window.color = _shift(Palette.blue, shift).withValues(alpha: 0.14);
    _roof.color = _shift(Palette.blue, shift).withValues(alpha: 0.35);
    _floorGrid.color = _shift(Palette.blue, shift).withValues(alpha: 0.2);
    final horizonY = _size.height * _horizonFrac;
    _sun.shader = Gradient.linear(
      Offset(0, horizonY - _size.height * 0.34),
      Offset(0, horizonY),
      // Dim violet into deep blue: atmosphere, never a colour that means
      // something in play.
      [
        _shift(const Color(0xFF4A2FA8), shift).withValues(alpha: 0.45),
        _shift(const Color(0xFF14246A), shift).withValues(alpha: 0.35),
      ],
    );
    _sunGlow.color = _shift(
      const Color(0xFF4A2FA8),
      shift,
    ).withValues(alpha: 0.18);
    _horizon.shader = Gradient.linear(
      Offset(0, horizonY - 60),
      Offset(0, horizonY + 30),
      [
        const Color(0x00000000),
        _shift(Palette.blue, shift).withValues(alpha: 0.18),
        const Color(0x00000000),
      ],
      const [0, 0.7, 1],
    );
  }

  @override
  void render(Canvas canvas) {
    if (_size.isEmpty) return;
    final step = game.run.milestones;
    final hq = game.highQuality;
    if (step != _hueStep) {
      _applyPalette(step);
      _bakeSun(hq);
    } else if (hq != _sunHq) {
      _bakeSun(hq);
    }
    canvas.drawRect(Offset.zero & _size, _gradient);

    final zoom = game.camera.viewfinder.zoom;
    final w = _size.width;
    final h = _size.height;
    final camX = game.viewLeft;

    _star.color = Palette.white.withValues(alpha: 0.35);
    final starShift = camX * 0.04 * zoom;
    for (var i = 0; i < _stars; i++) {
      final x = (_starX[i] * w * 1.5 - starShift) % (w * 1.5);
      canvas.drawCircle(Offset(x, _starY[i] * h), _starS[i] * zoom, _star);
    }

    final spacing = _gridSpacing * zoom;
    final horizonY = h * _horizonFrac;
    if (spacing >= 4) {
      final shift = (camX * _gridParallax * zoom) % spacing;
      for (var x = -shift; x < w; x += spacing) {
        canvas.drawLine(Offset(x, 0), Offset(x, horizonY), _grid);
      }
      for (var y = spacing * 0.5; y < horizonY; y += spacing) {
        canvas.drawLine(Offset(0, y), Offset(w, y), _grid);
      }
    }

    // Striped retro sun sitting on the horizon, far away, so it stays put.
    final sun = _sunImage;
    if (sun != null) canvas.drawImage(sun, _sunAt, _plain);

    _skyline(canvas, _farX, _farW, _farH, 0.1, horizonY, zoom, _skyFar, hq);
    _skyline(
      canvas,
      _nearX,
      _nearW,
      _nearH,
      0.2,
      horizonY,
      zoom,
      _skyNear,
      false,
    );

    // Perspective grid floor from the horizon down to the corridor floor.
    final floorScreen = GameTuning.floorY / GameTuning.worldHeight * h;
    canvas
      ..drawRect(Rect.fromLTRB(0, horizonY, w, floorScreen), _skyNear)
      ..drawRect(Rect.fromLTRB(0, horizonY - 60, w, horizonY + 30), _horizon);
    final depth = floorScreen - horizonY;
    final scroll = (camX * 0.004) % 1.0;
    for (var i = 0; i < 10; i++) {
      // Lines bunch up toward the horizon.
      final k = (i + 1 - scroll) / 10;
      final y = horizonY + depth * k * k;
      canvas.drawLine(Offset(0, y), Offset(w, y), _floorGrid);
    }
    final vanishX = w * 0.5;
    for (var i = -_floorLines ~/ 2; i <= _floorLines ~/ 2; i++) {
      final bottomX = vanishX + i * w * 0.14;
      canvas.drawLine(
        Offset(vanishX + i * w * 0.012, horizonY),
        Offset(bottomX, floorScreen),
        _floorGrid,
      );
    }

    final speed01 =
        ((game.run.speed - GameTuning.startSpeed) /
                (GameTuning.maxSpeed - GameTuning.startSpeed))
            .clamp(0.0, 1.0);
    // Kept sparse, short and faint: at top speed long bright streaks all
    // over the screen read as blur rather than speed.
    final count = (_speedLines * (0.2 + 0.3 * speed01) * (hq ? 1 : 0.5))
        .round();
    _line
      ..color = Palette.blue.withValues(alpha: 0.06 + 0.05 * speed01)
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
        if (windows) {
          canvas.drawLine(
            Offset(x, baseY - bh),
            Offset(x + bw, baseY - bh),
            _roof,
          );
        }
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
