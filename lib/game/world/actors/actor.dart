import 'dart:math' as math;

import 'package:curveshot/core/math/geometry.dart';
import 'package:curveshot/core/tuning.dart';

/// Stickmen and breakable props.
enum ActorKind {
  /// Shoot him: points times the combo.
  badGuy,

  /// Don't: points lost and the combo resets.
  goodGuy,

  /// Wooden crate.
  crate,

  /// Metal barrel.
  barrel,

  /// Glass pane.
  glass,

  /// Stack of bottles.
  bottles,

  /// Floating target board.
  target;

  /// True for the two stickman kinds.
  bool get isStickman => this == badGuy || this == goodGuy;

  /// Points for breaking this prop (0 for stickmen).
  int get propPoints => switch (this) {
    crate => GameTuning.cratePoints,
    barrel => GameTuning.barrelPoints,
    glass => GameTuning.glassPoints,
    bottles => GameTuning.bottlesPoints,
    target => GameTuning.targetPoints,
    _ => 0,
  };

  /// Extra catch reach past the bullet's radius. Good guys get none, so
  /// the forgiveness only ever helps the player.
  double get hitAssist => switch (this) {
    goodGuy => 0,
    badGuy => GameTuning.badGuyHitAssist,
    target => GameTuning.targetHitAssist,
    _ => GameTuning.propHitAssist,
  };

  /// Hitbox width.
  double get width => switch (this) {
    badGuy || goodGuy => GameTuning.stickmanWidth,
    crate => 46,
    barrel => 40,
    glass => 16,
    bottles => 40,
    target => 56,
  };

  /// Hitbox height.
  double get height => switch (this) {
    badGuy || goodGuy => GameTuning.stickmanHeight,
    crate => 46,
    barrel => 56,
    glass => 104,
    bottles => 46,
    target => 56,
  };
}

/// A stickman or prop. Plain Dart and pooled.
class Actor {
  /// Creates an empty actor.
  new();

  /// What it is.
  ActorKind kind = ActorKind.crate;

  /// Hitbox left edge.
  double x = 0;

  /// Hitbox top edge.
  double y = 0;

  /// Stands upside down on the ceiling.
  bool onCeiling = false;

  /// Still standing.
  bool alive = true;

  /// Idle animation phase.
  double phase = 0;

  /// Hitbox width.
  double get w => kind.width;

  /// Hitbox height.
  double get h => kind.height;

  /// Hitbox centre.
  double get centerX => x + w / 2;

  /// Hitbox centre.
  double get centerY => y + h / 2;

  /// Places the actor standing on the floor or ceiling, centred on [cx].
  void standAt(ActorKind kind, double cx, {required bool ceiling}) {
    this.kind = kind;
    onCeiling = ceiling;
    alive = true;
    x = cx - kind.width / 2;
    y = ceiling ? GameTuning.ceilingY : GameTuning.floorY - kind.height;
  }

  /// Places the actor floating, centred on `(cx, cy)`.
  void floatAt(ActorKind kind, double cx, double cy) {
    this.kind = kind;
    onCeiling = false;
    alive = true;
    x = cx - kind.width / 2;
    y = cy - kind.height / 2;
  }

  /// True when the capsule `a→b` with radius [r] touches this actor.
  bool hitsCapsule(double ax, double ay, double bx, double by, double r) {
    if (!alive) return false;
    final reach = r + kind.hitAssist;
    if (kind == ActorKind.target) {
      final rr = w / 2 + reach;
      return pointSegmentDistSq(centerX, centerY, ax, ay, bx, by) < rr * rr;
    }
    return segmentRectDistSq(ax, ay, bx, by, x, y, x + w, y + h) <
        reach * reach;
  }

  /// How far a target is drawn pulled toward a bullet [dist] away from its
  /// centre, as a fraction of that distance (0 = in place).
  ///
  /// The pull starts [GameTuning.targetMagnetRange] outside the catch reach
  /// and grows so that, at the moment of the catch, the drawn board just
  /// touches the bullet. Cosmetic only: catching uses [hitsCapsule].
  double magnetPull(double dist) {
    if (kind != ActorKind.target) return 0;
    const r = GameTuning.bulletRadius;
    final touch = w / 2 + r;
    final reach = touch + kind.hitAssist;
    const range = GameTuning.targetMagnetRange;
    if (dist >= reach + range || dist <= 0) return 0;
    final full = 1 - touch / math.max(dist, reach);
    final u = ((reach + range - dist) / range).clamp(0.0, 1.0);
    return full * u * u * (3 - 2 * u);
  }

  /// Where a target is drawn this frame; see [magnetTo].
  double drawX = 0;

  /// Where a target is drawn this frame; see [magnetTo].
  double drawY = 0;

  /// Sets [drawX], [drawY] to the centre pulled toward the nearest point
  /// of the bullet's capsule core `a→b` by [magnetPull].
  void magnetTo(double ax, double ay, double bx, double by) {
    final cx = centerX;
    final cy = centerY;
    final dx = bx - ax;
    final dy = by - ay;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0
        ? 0.0
        : (((cx - ax) * dx + (cy - ay) * dy) / len2).clamp(0.0, 1.0);
    final px = ax + dx * t;
    final py = ay + dy * t;
    final pull = magnetPull(
      math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy)),
    );
    drawX = cx + (px - cx) * pull;
    drawY = cy + (py - cy) * pull;
  }

  /// Squared distance from segment `a→b` to the hitbox.
  double distSq(double ax, double ay, double bx, double by) =>
      segmentRectDistSq(ax, ay, bx, by, x, y, x + w, y + h);
}
