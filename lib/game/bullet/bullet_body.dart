import 'dart:math' as math;

import 'package:curveshot/core/math/easing.dart';
import 'package:curveshot/core/tuning.dart';

/// Which solid surface the bullet is touching, if any.
enum SurfaceContact {
  /// Flying freely.
  none,

  /// Sliding along the floor.
  floor,

  /// Sliding along the ceiling.
  ceiling,
}

/// The bullet's physics state. Plain Dart, stepped at a fixed rate.
///
/// Forward speed is set from outside each step. Vertical speed is driven by
/// gravity, which points down (`gravityDir == 1`) or up (`gravityDir == -1`).
/// A flip only changes the gravity direction, so momentum carries through and
/// the path curves smoothly.
class BulletBody {
  /// Creates a bullet between [ceilingY] and [floorY].
  new({
    this.ceilingY = GameTuning.ceilingY,
    this.floorY = GameTuning.floorY,
    this.radius = GameTuning.bulletRadius,
    this.gravity = GameTuning.gravity,
    this.maxFallSpeed = GameTuning.maxFallSpeed,
    this.rotationSharpness = GameTuning.rotationSharpness,
    this.landingFlare = GameTuning.landingFlare,
  }) {
    reset();
  }

  /// World y of the ceiling surface.
  final double ceilingY;

  /// World y of the floor surface.
  final double floorY;

  /// Capsule radius used against the floor and ceiling.
  final double radius;

  /// Gravity acceleration in units/s².
  final double gravity;

  /// Vertical speed cap in units/s.
  final double maxFallSpeed;

  /// How quickly the nose turns toward the direction of travel.
  final double rotationSharpness;

  /// Distance from a surface over which the nose levels out.
  final double landingFlare;

  /// Position.
  double x = 0;

  /// Position.
  double y = 0;

  /// Velocity in units/s.
  double vx = 0;

  /// Velocity in units/s.
  double vy = 0;

  /// +1 when gravity pulls down, -1 when it pulls up.
  int gravityDir = 1;

  /// Smoothed heading in radians.
  double angle = 0;

  /// Position at the start of the last step, for render interpolation.
  double prevX = 0;

  /// Position at the start of the last step, for render interpolation.
  double prevY = 0;

  /// Heading at the start of the last step, for render interpolation.
  double prevAngle = 0;

  /// Surface touched at the end of the last step.
  SurfaceContact contact = SurfaceContact.none;

  /// Puts the bullet back at its start state.
  void reset({
    double startX = GameTuning.bulletStartX,
    double startY = GameTuning.bulletStartY,
  }) {
    x = prevX = startX;
    y = prevY = startY;
    vx = 0;
    vy = 0;
    gravityDir = 1;
    angle = prevAngle = 0;
    contact = SurfaceContact.none;
  }

  /// Flips gravity. Vertical speed is kept on purpose.
  void flip() => gravityDir = -gravityDir;

  /// Keeps the body still for one step (used during hit-stop) so render
  /// interpolation doesn't drift.
  void hold() {
    prevX = x;
    prevY = y;
    prevAngle = angle;
  }

  /// Advances the body by [dt] seconds at forward [speed].
  void step(double dt, double speed) {
    prevX = x;
    prevY = y;
    prevAngle = angle;

    vx = speed;
    vy = (vy + gravity * gravityDir * dt).clamp(-maxFallSpeed, maxFallSpeed);
    x += vx * dt;
    y += vy * dt;

    final top = ceilingY + radius;
    final bottom = floorY - radius;
    if (y >= bottom) {
      y = bottom;
      if (vy > 0) vy = 0;
      contact = SurfaceContact.floor;
    } else if (y <= top) {
      y = top;
      if (vy < 0) vy = 0;
      contact = SurfaceContact.ceiling;
    } else {
      contact = SurfaceContact.none;
    }

    final target = math.atan2(vy, vx);
    angle += wrapAngle(target - angle) * damp(rotationSharpness, dt);
    // Level the nose near a surface: it may only tilt toward the floor or
    // ceiling as far as there is room, so the bullet lands flat and slides.
    final down = math.asin(math.min(1, (bottom - y) / landingFlare));
    final up = math.asin(math.min(1, (y - top) / landingFlare));
    angle = angle.clamp(-up, down);
  }

  /// Interpolated x for rendering between steps.
  double renderX(double alpha) => lerpDouble(prevX, x, alpha);

  /// Interpolated y for rendering between steps.
  double renderY(double alpha) => lerpDouble(prevY, y, alpha);

  /// Interpolated heading for rendering between steps.
  double renderAngle(double alpha) =>
      prevAngle + wrapAngle(angle - prevAngle) * alpha;
}
