import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/chunk.dart';
import 'package:curveshot/game/world/generator/level_generator.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// The live part of the endless level: the chunk the bullet is in plus a
/// few ahead. Chunks behind the camera go back to the pool.
class Level {
  /// Creates a level for [seed].
  new(int seed)
    : _generator = LevelGenerator(
        seed,
        Pool<Obstacle>(Obstacle.new, prefill: 384),
        actorPool: Pool<Actor>(Actor.new, prefill: 96),
      ) {
    _ensureAhead(GameTuning.bulletStartX);
  }

  final LevelGenerator _generator;
  final Pool<Chunk> _chunkPool = Pool<Chunk>(Chunk.new, prefill: 5);

  /// Active chunks, left to right.
  final List<Chunk> chunks = [];

  /// Obstacle pool, exposed for the debug overlay.
  Pool<Obstacle> get obstaclePool => _generator.obstaclePool;

  /// Actor pool, exposed for the debug overlay.
  Pool<Actor> get actorPool => _generator.actorPool;

  /// Chunk pool, exposed for the debug overlay.
  Pool<Chunk> get chunkPool => _chunkPool;

  /// Recycles chunks far behind [bulletX] and builds new ones ahead.
  void update(double bulletX) {
    while (chunks.isNotEmpty &&
        chunks.first.endX < bulletX - GameTuning.chunkReleaseBehind) {
      _release(chunks.removeAt(0));
    }
    _ensureAhead(bulletX);
  }

  void _ensureAhead(double bulletX) {
    final wanted =
        bulletX + GameTuning.chunkWidth * (GameTuning.chunksAhead + 1);
    while (chunks.isEmpty || chunks.last.endX < wanted) {
      final chunk = _chunkPool.acquire();
      _generator.fill(chunk);
      chunks.add(chunk);
    }
  }

  void _release(Chunk chunk) {
    chunk.obstacles.forEach(obstaclePool.release);
    chunk.actors.forEach(actorPool.release);
    chunk.actors.clear();
    chunk.obstacles.clear();
    _chunkPool.release(chunk);
  }

  /// True when the capsule `a→b` with radius [r] touches any obstacle at
  /// time [t].
  bool hitsCapsule(
    double ax,
    double ay,
    double bx,
    double by,
    double r, {
    required double t,
  }) {
    final left = (ax < bx ? ax : bx) - r;
    final right = (ax > bx ? ax : bx) + r;
    for (final chunk in chunks) {
      if (chunk.endX < left || chunk.startX > right) continue;
      for (final o in chunk.obstacles) {
        if (o.maxX < left || o.minX > right) continue;
        if (o.hitsCapsule(ax, ay, bx, by, r, t: t)) return true;
      }
    }
    return false;
  }

  /// The first live actor the capsule `a→b` with radius [r] touches, or
  /// null.
  Actor? actorHit(double ax, double ay, double bx, double by, double r) {
    final left = (ax < bx ? ax : bx) - r;
    final right = (ax > bx ? ax : bx) + r;
    for (final chunk in chunks) {
      if (chunk.endX < left || chunk.startX > right) continue;
      for (final a in chunk.actors) {
        if (!a.alive || a.x + a.w < left || a.x > right) continue;
        if (a.hitsCapsule(ax, ay, bx, by, r)) return a;
      }
    }
    return null;
  }

  /// The first obstacle the capsule `a→b` with radius [r] touches at time
  /// [t], or null.
  Obstacle? obstacleNear(
    double ax,
    double ay,
    double bx,
    double by,
    double r, {
    required double t,
  }) {
    final left = (ax < bx ? ax : bx) - r;
    final right = (ax > bx ? ax : bx) + r;
    for (final chunk in chunks) {
      if (chunk.endX < left || chunk.startX > right) continue;
      for (final o in chunk.obstacles) {
        if (o.maxX < left || o.minX > right) continue;
        if (o.hitsCapsule(ax, ay, bx, by, r, t: t)) return o;
      }
    }
    return null;
  }
}
