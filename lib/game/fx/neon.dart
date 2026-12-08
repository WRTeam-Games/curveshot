import 'dart:ui';

import 'package:curveshot/app/palette.dart';

/// Draws a shape as a neon tube in three passes, back to front: a wide
/// blurred halo, a tighter bloom and a thin white-hot core. Halo and bloom
/// are added (`BlendMode.plus`), so overlapping glows brighten toward white.
///
/// One pen holds its paints for life; [color] and [width] only change paint
/// fields, so drawing never allocates. On low quality the halo blur is
/// skipped and the bloom is a plain wide stroke.
class NeonPen {
  /// Creates a pen with a core stroke [width] in world units.
  new({double width = 3, this.highQuality = true}) {
    this.width = width;
  }

  /// Use the blurred halo.
  bool highQuality;

  final Paint _halo = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus;
  final Paint _bloom = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.plus;
  final Paint _core = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Paint _fill = Paint();

  double _width = 3;
  double _sigma = -1;
  Color? _color;
  double? _glow;
  late Color _haloColor;
  late Color _bloomColor;
  late Color _coreColor;

  /// Core stroke width.
  double get width => _width;

  set width(double value) {
    _width = value;
    _core.strokeWidth = value;
    _bloom.strokeWidth = value * 2.6;
    _halo.strokeWidth = value * 3.2;
    final sigma = value * 1.6;
    if (sigma != _sigma) {
      _sigma = sigma;
      _halo.maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    }
  }

  /// Sets the tube colour. [glow] scales the halo and bloom strength, for
  /// pulsing.
  void color(Color c, {double glow = 1}) {
    final colorChanged = c != _color;
    final glowChanged = glow != _glow;
    if (!colorChanged && !glowChanged) return;

    if (colorChanged) {
      _color = c;
      _coreColor = Palette.hot(c, 0.55);
      _fill.color = c;
    }
    if (colorChanged || glowChanged) {
      _glow = glow;
      _haloColor = c.withValues(alpha: (0.55 * glow).clamp(0, 1));
      _bloomColor = c.withValues(alpha: (0.30 * glow).clamp(0, 1));
      _halo.color = _haloColor;
      _bloom.color = _bloomColor;
      _core.color = _coreColor;
    }
  }

  /// Strokes [path] as a neon tube.
  void path(Canvas canvas, Path path) {
    if (highQuality) canvas.drawPath(path, _halo);
    canvas
      ..drawPath(path, _bloom)
      ..drawPath(path, _core);
  }

  /// Strokes a line as a neon tube.
  void line(Canvas canvas, Offset a, Offset b) {
    if (highQuality) canvas.drawLine(a, b, _halo);
    canvas
      ..drawLine(a, b, _bloom)
      ..drawLine(a, b, _core);
  }

  /// Strokes a circle outline as a neon tube.
  void circle(Canvas canvas, Offset c, double r) {
    if (highQuality) canvas.drawCircle(c, r, _halo);
    canvas
      ..drawCircle(c, r, _bloom)
      ..drawCircle(c, r, _core);
  }

  /// Strokes a rectangle outline as a neon tube.
  void rect(Canvas canvas, Rect r) {
    if (highQuality) canvas.drawRect(r, _halo);
    canvas
      ..drawRect(r, _bloom)
      ..drawRect(r, _core);
  }

  /// Strokes an arc as a neon tube.
  void arc(Canvas canvas, Rect oval, double start, double sweep) {
    if (highQuality) canvas.drawArc(oval, start, sweep, false, _halo);
    canvas
      ..drawArc(oval, start, sweep, false, _bloom)
      ..drawArc(oval, start, sweep, false, _core);
  }

  /// Fills [path] in the solid tube colour, with no glow.
  void fillPath(Canvas canvas, Path path) => canvas.drawPath(path, _fill);

  /// Fills a circle in the solid tube colour, with no glow.
  void fillCircle(Canvas canvas, Offset c, double r) =>
      canvas.drawCircle(c, r, _fill);
}
