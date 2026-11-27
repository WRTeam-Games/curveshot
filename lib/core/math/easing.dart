import 'dart:math' as math;

/// Linear interpolation from [a] to [b] by [t].
double lerpDouble(double a, double b, double t) => a + (b - a) * t;

/// Hermite smoothstep of [x] between [edge0] and [edge1], clamped to 0..1.
double smoothstep(double edge0, double edge1, double x) {
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Frame-rate independent smoothing factor for exponential approach.
///
/// Use as `value += (target - value) * damp(sharpness, dt)`.
double damp(double sharpness, double dt) => 1 - math.exp(-sharpness * dt);

/// Wraps [angle] into `(-pi, pi]`.
double wrapAngle(double angle) {
  var a = angle;
  while (a > math.pi) {
    a -= 2 * math.pi;
  }
  while (a <= -math.pi) {
    a += 2 * math.pi;
  }
  return a;
}
