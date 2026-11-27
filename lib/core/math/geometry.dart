import 'dart:math' as math;

/// Allocation-free 2D distance helpers. Every shape in the game is either an
/// axis-aligned rectangle or a capsule (a segment with a radius; a circle is
/// a capsule with zero length).

/// Squared distance from point `p` to segment `ab`.
double pointSegmentDistSq(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final abx = bx - ax;
  final aby = by - ay;
  final lenSq = abx * abx + aby * aby;
  var t = 0.0;
  if (lenSq > 1e-12) {
    t = (((px - ax) * abx + (py - ay) * aby) / lenSq).clamp(0.0, 1.0);
  }
  final dx = ax + abx * t - px;
  final dy = ay + aby * t - py;
  return dx * dx + dy * dy;
}

double _cross(
  double ax,
  double ay,
  double bx,
  double by,
  double cx,
  double cy,
) => (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);

/// True when segments `ab` and `cd` cross or touch.
bool segmentsIntersect(
  double ax,
  double ay,
  double bx,
  double by,
  double cx,
  double cy,
  double dx,
  double dy,
) {
  final d1 = _cross(cx, cy, dx, dy, ax, ay);
  final d2 = _cross(cx, cy, dx, dy, bx, by);
  final d3 = _cross(ax, ay, bx, by, cx, cy);
  final d4 = _cross(ax, ay, bx, by, dx, dy);
  if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
      ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
    return true;
  }
  return (d1 == 0 && _onSegment(cx, cy, dx, dy, ax, ay)) ||
      (d2 == 0 && _onSegment(cx, cy, dx, dy, bx, by)) ||
      (d3 == 0 && _onSegment(ax, ay, bx, by, cx, cy)) ||
      (d4 == 0 && _onSegment(ax, ay, bx, by, dx, dy));
}

bool _onSegment(
  double ax,
  double ay,
  double bx,
  double by,
  double px,
  double py,
) =>
    px >= math.min(ax, bx) &&
    px <= math.max(ax, bx) &&
    py >= math.min(ay, by) &&
    py <= math.max(ay, by);

/// Squared distance between segments `ab` and `cd`.
double segmentSegmentDistSq(
  double ax,
  double ay,
  double bx,
  double by,
  double cx,
  double cy,
  double dx,
  double dy,
) {
  if (segmentsIntersect(ax, ay, bx, by, cx, cy, dx, dy)) return 0;
  return math.min(
    math.min(
      pointSegmentDistSq(ax, ay, cx, cy, dx, dy),
      pointSegmentDistSq(bx, by, cx, cy, dx, dy),
    ),
    math.min(
      pointSegmentDistSq(cx, cy, ax, ay, bx, by),
      pointSegmentDistSq(dx, dy, ax, ay, bx, by),
    ),
  );
}

/// Squared distance from point `p` to the rectangle `[l, r] x [t, b]`.
double pointRectDistSq(
  double px,
  double py,
  double l,
  double t,
  double r,
  double b,
) {
  final dx = px < l ? l - px : (px > r ? px - r : 0.0);
  final dy = py < t ? t - py : (py > b ? py - b : 0.0);
  return dx * dx + dy * dy;
}

/// Squared distance from segment `ab` to the rectangle `[l, r] x [t, b]`.
/// Zero when they overlap.
double segmentRectDistSq(
  double ax,
  double ay,
  double bx,
  double by,
  double l,
  double t,
  double r,
  double b,
) {
  final da = pointRectDistSq(ax, ay, l, t, r, b);
  if (da == 0) return 0;
  final db = pointRectDistSq(bx, by, l, t, r, b);
  if (db == 0) return 0;
  if (segmentsIntersect(ax, ay, bx, by, l, t, r, t) ||
      segmentsIntersect(ax, ay, bx, by, r, t, r, b) ||
      segmentsIntersect(ax, ay, bx, by, l, b, r, b) ||
      segmentsIntersect(ax, ay, bx, by, l, t, l, b)) {
    return 0;
  }
  var best = math.min(da, db);
  best = math.min(best, pointSegmentDistSq(l, t, ax, ay, bx, by));
  best = math.min(best, pointSegmentDistSq(r, t, ax, ay, bx, by));
  best = math.min(best, pointSegmentDistSq(l, b, ax, ay, bx, by));
  return math.min(best, pointSegmentDistSq(r, b, ax, ay, bx, by));
}
