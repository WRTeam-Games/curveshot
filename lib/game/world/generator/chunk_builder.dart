import 'dart:math' as math;

import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/chunk.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// What patterns use to place obstacles in a chunk.
///
/// Every obstacle goes through [tryAdd], which rejects anything whose motion
/// envelope comes within [required] of the safe path. That check is the
/// playability guarantee.
class ChunkBuilder {
  /// Creates a builder for [chunk] at difficulty [params].
  new(this.chunk, this.params, this._pool);

  /// Chunk being filled.
  final Chunk chunk;

  /// Difficulty for this chunk.
  final DifficultyParams params;

  final Pool<Obstacle> _pool;

  /// Distance any obstacle must keep from the safe path's centre line.
  double get required => GameTuning.bulletReach + params.clearance;

  /// A fresh obstacle from the pool. Pass it to [tryAdd] or [discard].
  Obstacle obtain() => _pool.acquire()..reset();

  /// Returns an unused obstacle to the pool.
  void discard(Obstacle o) => _pool.release(o);

  /// Adds [o] if it keeps clear of the safe path and sits inside the chunk.
  /// Otherwise it goes back to the pool. Returns whether it was added.
  bool tryAdd(Obstacle o) {
    if (o.minX < chunk.startX ||
        o.maxX > chunk.endX ||
        _overlapsExisting(o) ||
        !isClear(o)) {
      discard(o);
      return false;
    }
    chunk.obstacles.add(o);
    return true;
  }

  /// Gap kept between obstacles so they read as separate shapes.
  static const double _spacing = 18;

  bool _overlapsExisting(Obstacle o) {
    for (final other in chunk.obstacles) {
      // Blocks may sit edge to edge (tunnels); everything else keeps apart.
      final touching =
          o.kind == ObstacleKind.block && other.kind == ObstacleKind.block;
      if (o.overlaps(other, margin: touching ? -0.5 : _spacing)) return true;
    }
    return false;
  }

  /// True when [o]'s whole motion envelope keeps at least [required] away
  /// from every safe-path segment.
  bool isClear(Obstacle o) {
    final req = required;
    final reqSq = req * req;
    final first = math.max(0, chunk.lowerBound(o.minX - req) - 1);
    final last = math.min(chunk.pathCount - 1, chunk.lowerBound(o.maxX + req));
    final xs = chunk.pathX;
    final ys = chunk.pathY;
    for (var i = first; i < last; i++) {
      if (o.envelopeDistSq(xs[i], ys[i], xs[i + 1], ys[i + 1]) < reqSq) {
        return false;
      }
    }
    return true;
  }

  /// Lowest and highest safe-path y between [x0] and [x1] (inclusive of one
  /// sample either side). Returns `(minY, maxY)`.
  (double, double) pathYRange(double x0, double x1) {
    final first = math.max(0, chunk.lowerBound(x0) - 1);
    final last = math.min(chunk.pathCount - 1, chunk.lowerBound(x1));
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (var i = first; i <= last; i++) {
      final y = chunk.pathY[i];
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
    return (minY, maxY);
  }

  /// Safe-path y at [x] (nearest sample).
  double pathYAt(double x) {
    final i = math.min(chunk.pathCount - 1, chunk.lowerBound(x));
    return chunk.pathY[i];
  }
}
