import 'dart:math' as math;

import 'package:curveshot/core/math/geometry.dart';
import 'package:curveshot/core/tuning.dart';

/// The kinds of obstacle the generator can place.
enum ObstacleKind {
  /// A row of spikes on the floor or ceiling. Rect `x, y, w, h`.
  spikes,

  /// A solid block (wall halves, tunnel blocks). Rect `x, y, w, h`.
  block,

  /// A spinning cog at `x, y` with radius `radius`.
  cog,

  /// A saw blade moving along a rail from `x, y` to `x + railX, y + railY`.
  saw,

  /// A pillar rising from the floor or ceiling and moving on a sine wave.
  /// `x` and `w` are its horizontal span, `h` its mid height, `travel` its
  /// amplitude.
  pillar,
}

/// One obstacle. Plain Dart and pooled: [reset] clears it for reuse.
///
/// [hitsCapsule] tests the exact shape at a moment in time. [envelopeDistSq]
/// covers the obstacle's whole motion range; the generator uses it so a
/// moving obstacle can never reach the safe path.
class Obstacle {
  /// Creates an empty obstacle.
  new();

  /// What this obstacle is.
  ObstacleKind kind = ObstacleKind.block;

  /// Left edge, or centre for round obstacles.
  double x = 0;

  /// Top edge, or centre for round obstacles.
  double y = 0;

  /// Width.
  double w = 0;

  /// Height (mid height for pillars).
  double h = 0;

  /// Radius of cogs and saws.
  double radius = 0;

  /// Saw rail offset.
  double railX = 0;

  /// Saw rail offset.
  double railY = 0;

  /// Pillar amplitude.
  double travel = 0;

  /// Motion speed in radians/s (saw travel, pillar bob, cog spin).
  double speed = 0;

  /// Motion phase in radians.
  double phase = 0;

  /// True when attached to the ceiling (spikes, pillars).
  bool onCeiling = false;

  /// Clears every field.
  void reset() {
    kind = ObstacleKind.block;
    x = y = w = h = radius = railX = railY = travel = speed = phase = 0;
    onCeiling = false;
  }

  /// Sets this up as a rectangle of [kind].
  void setRect(
    ObstacleKind kind,
    double left,
    double top,
    double width,
    double height, {
    bool ceiling = false,
  }) {
    reset();
    this.kind = kind;
    x = left;
    y = top;
    w = width;
    h = height;
    onCeiling = ceiling;
  }

  /// Leftmost x the obstacle can ever cover.
  double get minX => switch (kind) {
    ObstacleKind.cog => x - radius,
    ObstacleKind.saw => math.min(x, x + railX) - radius,
    _ => x,
  };

  /// Rightmost x the obstacle can ever cover.
  double get maxX => switch (kind) {
    ObstacleKind.cog => x + radius,
    ObstacleKind.saw => math.max(x, x + railX) + radius,
    _ => x + w,
  };

  /// Highest y the obstacle can ever cover.
  double get minY => switch (kind) {
    ObstacleKind.cog => y - radius,
    ObstacleKind.saw => math.min(y, y + railY) - radius,
    ObstacleKind.pillar =>
      onCeiling ? GameTuning.ceilingY : GameTuning.floorY - h - travel,
    _ => y,
  };

  /// Lowest y the obstacle can ever cover.
  double get maxY => switch (kind) {
    ObstacleKind.cog => y + radius,
    ObstacleKind.saw => math.max(y, y + railY) + radius,
    ObstacleKind.pillar =>
      onCeiling ? GameTuning.ceilingY + h + travel : GameTuning.floorY,
    _ => y + h,
  };

  /// True when this obstacle's motion bounds overlap [other]'s, with
  /// [margin] of breathing room.
  bool overlaps(Obstacle other, {double margin = 0}) =>
      minX < other.maxX + margin &&
      maxX > other.minX - margin &&
      minY < other.maxY + margin &&
      maxY > other.minY - margin;

  // ---------------------------------------------------------------------------
  // Motion
  // ---------------------------------------------------------------------------

  /// Saw centre progress along its rail at time [t], 0 to 1.
  double sawProgress(double t) => 0.5 + 0.5 * math.sin(speed * t + phase);

  /// Cog rotation at time [t], radians.
  double cogAngle(double t) => speed * t + phase;

  /// Pillar height at time [t].
  double pillarHeight(double t) => h + travel * math.sin(speed * t + phase);

  /// Top and bottom of a rect-like obstacle at time [t].
  double topAt(double t) {
    if (kind != ObstacleKind.pillar) return y;
    return onCeiling
        ? GameTuning.ceilingY
        : GameTuning.floorY - pillarHeight(t);
  }

  /// Bottom of a rect-like obstacle at time [t].
  double bottomAt(double t) {
    if (kind != ObstacleKind.pillar) return y + h;
    return onCeiling
        ? GameTuning.ceilingY + pillarHeight(t)
        : GameTuning.floorY;
  }

  // ---------------------------------------------------------------------------
  // Collision
  // ---------------------------------------------------------------------------

  /// Spike hitboxes are a little smaller than the drawn triangles.
  static const double _spikeInset = 5;
  static const double _spikeTipForgiveness = 0.25;

  /// Cog teeth: two bars through the centre.
  static const double _cogHub = 0.62;
  static const double _cogBarCap = 0.2;

  /// True when the capsule `a→b` with radius [r] touches this obstacle at
  /// time [t].
  bool hitsCapsule(
    double ax,
    double ay,
    double bx,
    double by,
    double r, {
    required double t,
  }) {
    final rSq = r * r;
    switch (kind) {
      case ObstacleKind.spikes:
        final forgive = h * _spikeTipForgiveness;
        final top = onCeiling ? y : y + forgive;
        final bottom = onCeiling ? y + h - forgive : y + h;
        return segmentRectDistSq(
              ax,
              ay,
              bx,
              by,
              x + _spikeInset,
              top,
              x + w - _spikeInset,
              bottom,
            ) <
            rSq;
      case ObstacleKind.block:
      case ObstacleKind.pillar:
        return segmentRectDistSq(
              ax,
              ay,
              bx,
              by,
              x,
              topAt(t),
              x + w,
              bottomAt(t),
            ) <
            rSq;
      case ObstacleKind.cog:
        final hub = radius * _cogHub + r;
        if (pointSegmentDistSq(x, y, ax, ay, bx, by) < hub * hub) return true;
        final cap = radius * _cogBarCap;
        final reach = radius - cap;
        final angle = cogAngle(t);
        for (var i = 0; i < 2; i++) {
          final a = angle + i * math.pi / 2;
          final dx = math.cos(a) * reach;
          final dy = math.sin(a) * reach;
          final d = segmentSegmentDistSq(
            x - dx,
            y - dy,
            x + dx,
            y + dy,
            ax,
            ay,
            bx,
            by,
          );
          if (d < (cap + r) * (cap + r)) return true;
        }
        return false;
      case ObstacleKind.saw:
        final p = sawProgress(t);
        final cx = x + railX * p;
        final cy = y + railY * p;
        final hit = radius * 0.9 + r;
        return pointSegmentDistSq(cx, cy, ax, ay, bx, by) < hit * hit;
    }
  }

  /// Squared distance from segment `a→b` to everything this obstacle could
  /// ever cover, over its whole motion.
  double envelopeDistSq(double ax, double ay, double bx, double by) {
    switch (kind) {
      case ObstacleKind.spikes:
      case ObstacleKind.block:
        return segmentRectDistSq(ax, ay, bx, by, x, y, x + w, y + h);
      case ObstacleKind.pillar:
        final maxH = h + travel;
        final top = onCeiling ? GameTuning.ceilingY : GameTuning.floorY - maxH;
        final bottom = onCeiling
            ? GameTuning.ceilingY + maxH
            : GameTuning.floorY;
        return segmentRectDistSq(ax, ay, bx, by, x, top, x + w, bottom);
      case ObstacleKind.cog:
        final d = math.sqrt(pointSegmentDistSq(x, y, ax, ay, bx, by)) - radius;
        return d <= 0 ? 0 : d * d;
      case ObstacleKind.saw:
        final d =
            math.sqrt(
              segmentSegmentDistSq(x, y, x + railX, y + railY, ax, ay, bx, by),
            ) -
            radius;
        return d <= 0 ? 0 : d * d;
    }
  }
}
