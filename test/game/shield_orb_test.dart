import 'dart:math' as math;

import 'package:curveshot/core/math/geometry.dart';
import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/run_controller.dart';
import 'package:curveshot/game/run/run_events.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/chunk.dart';
import 'package:curveshot/game/world/generator/level_generator.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';
import 'package:flutter_test/flutter_test.dart';

const double _dt = 1 / GameTuning.simHz;

/// Puts a shield orb right on the bullet in the runway and steps once.
/// Returns the shield pickup event, if any.
RunEvent? _catchOrb(RunController run) {
  run.events.clear();
  final b = run.bullet;
  final orb = Actor()..floatAt(ActorKind.shield, b.x + 20, b.y);
  run.level.chunks.first.actors.add(orb);
  run.step(_dt);
  expect(orb.alive, isFalse);
  for (var i = 0; i < run.events.length; i++) {
    if (run.events[i].type == RunEventType.shieldPickup) return run.events[i];
  }
  return null;
}

/// Distance from [a]'s centre to the chunk's safe path.
double _pathDist(Chunk chunk, Actor a) {
  var best = double.infinity;
  for (var i = 0; i < chunk.pathCount - 1; i++) {
    final d = pointSegmentDistSq(
      a.centerX,
      a.centerY,
      chunk.pathX[i],
      chunk.pathY[i],
      chunk.pathX[i + 1],
      chunk.pathY[i + 1],
    );
    if (d < best) best = d;
  }
  return math.sqrt(best);
}

void main() {
  test('a shield orb restores one shield, never above the start', () {
    final run = RunController(seed: 4)
      ..step(_dt)
      ..shields = 1;
    final score = run.scoring.score;

    var e = _catchOrb(run);
    expect(e, isNotNull);
    expect(e!.value, 0);
    expect(run.shields, 2);

    e = _catchOrb(run);
    expect(run.shields, GameTuning.startingShields);
    expect(e!.value, 0);
    expect(run.scoring.score - score, lessThan(GameTuning.shieldOrbPoints));
  });

  test('a shield orb with full shields pays points instead', () {
    final run = RunController(seed: 4)..step(_dt);
    expect(run.shields, GameTuning.startingShields);
    final before = run.scoring.score;
    final combo = run.scoring.combo;

    final e = _catchOrb(run);
    expect(run.shields, GameTuning.startingShields);
    expect(e!.value, GameTuning.shieldOrbPoints * run.scoring.level);
    expect(
      run.scoring.score - before,
      greaterThanOrEqualTo(GameTuning.shieldOrbPoints),
    );
    expect(run.scoring.combo, combo);
  });

  test('shield orbs are caught only by touching them', () {
    final a = Actor()..floatAt(ActorKind.shield, 500, 300);
    final reach = ActorKind.shield.width / 2 + GameTuning.bulletRadius;
    expect(ActorKind.shield.isFloating, isTrue);
    expect(
      a.hitsCapsule(400, 300 - reach + 1, 600, 300 - reach + 1, 10),
      isTrue,
    );
    expect(
      a.hitsCapsule(400, 300 - reach - 1, 600, 300 - reach - 1, 10),
      isFalse,
    );
  });

  test('the generator places shield orbs on the path, never early', () {
    const from =
        GameTuning.bulletStartX +
        GameTuning.shieldOrbFrom * GameTuning.unitsPerMeter;
    var orbs = 0;
    var chunks = 0;
    for (final seed in [1, 42, 777]) {
      final pool = Pool<Actor>(Actor.new);
      final generator = LevelGenerator(
        seed,
        Pool<Obstacle>(Obstacle.new),
        actorPool: pool,
      );
      final chunk = Chunk();
      for (var i = 0; i < 200; i++) {
        chunk.actors.forEach(pool.release);
        generator.fill(chunk);
        chunks++;
        var inChunk = 0;
        for (final a in chunk.actors) {
          if (a.kind != ActorKind.shield) continue;
          orbs++;
          inChunk++;
          expect(a.centerX, greaterThanOrEqualTo(from), reason: 'seed $seed');
          // The safe path flies through it (it sits between the path and
          // its slightly mistimed copies), in open air.
          expect(
            _pathDist(chunk, a),
            lessThan(a.w / 2 + GameTuning.bulletRadius),
            reason: 'seed $seed',
          );
          expect(a.y, greaterThan(GameTuning.ceilingY));
          expect(a.y + a.h, lessThan(GameTuning.floorY));
        }
        expect(inChunk, lessThanOrEqualTo(1));
      }
    }
    // Rare but present: roughly the chance per chunk, give or take.
    expect(orbs, greaterThan(chunks * GameTuning.shieldOrbChance * 0.3));
    expect(orbs, lessThan(chunks * GameTuning.shieldOrbChance * 1.5));
  });

  test('same seed places the same shield orbs', () {
    List<double> orbs(int seed) {
      final generator = LevelGenerator(
        seed,
        Pool<Obstacle>(Obstacle.new),
        actorPool: Pool<Actor>(Actor.new),
      );
      final out = <double>[];
      for (var i = 0; i < 80; i++) {
        final chunk = Chunk();
        generator.fill(chunk);
        for (final a in chunk.actors) {
          if (a.kind == ActorKind.shield) out.add(a.centerX);
        }
      }
      return out;
    }

    expect(orbs(11), orbs(11));
    expect(orbs(11), isNotEmpty);
  });
}
