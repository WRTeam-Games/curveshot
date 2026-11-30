import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/run_controller.dart';
import 'package:curveshot/game/world/chunk.dart';
import 'package:curveshot/game/world/generator/level_generator.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';
import 'package:flutter_test/flutter_test.dart';

const double _dt = 1 / GameTuning.simHz;

/// Minimum envelope distance from [o] to the chunk's safe path.
double _minDistance(Chunk chunk, Obstacle o) {
  var best = double.infinity;
  for (var i = 0; i < chunk.pathCount - 1; i++) {
    final x = chunk.pathX[i];
    if (x < o.minX - 400 || x > o.maxX + 400) continue;
    final d = o.envelopeDistSq(
      chunk.pathX[i],
      chunk.pathY[i],
      chunk.pathX[i + 1],
      chunk.pathY[i + 1],
    );
    if (d < best) best = d;
  }
  return best;
}

void main() {
  test('10,000 chunks: the safe path never touches an obstacle', () {
    const seeds = [1, 42, 777, 20261127];
    const perSeed = 2500;
    const required = GameTuning.bulletReach + GameTuning.minClearance;
    var obstacles = 0;
    final kinds = <ObstacleKind>{};
    for (final seed in seeds) {
      final pool = Pool<Obstacle>(Obstacle.new);
      final generator = LevelGenerator(seed, pool);
      final chunk = Chunk();
      for (var i = 0; i < perSeed; i++) {
        chunk.obstacles.forEach(pool.release);
        generator.fill(chunk);
        expect(chunk.clearance, greaterThanOrEqualTo(GameTuning.minClearance));
        for (final o in chunk.obstacles) {
          obstacles++;
          kinds.add(o.kind);
          expect(o.minX, greaterThanOrEqualTo(chunk.startX));
          expect(o.maxX, lessThanOrEqualTo(chunk.endX));
          final d = _minDistance(chunk, o);
          expect(
            d,
            greaterThanOrEqualTo(required * required - 1e-6),
            reason: 'seed $seed chunk ${chunk.index} ${o.kind}',
          );
        }
      }
    }
    expect(obstacles, greaterThan(50000));
    expect(kinds, ObstacleKind.values.toSet());
  });

  test('same seed builds the same level', () {
    List<String> describe(int seed) {
      final generator = LevelGenerator(seed, Pool<Obstacle>(Obstacle.new));
      final out = <String>[];
      for (var i = 0; i < 40; i++) {
        final chunk = Chunk();
        generator.fill(chunk);
        for (final o in chunk.obstacles) {
          out.add(
            '${o.kind} ${o.x.toStringAsFixed(3)} ${o.y.toStringAsFixed(3)}',
          );
        }
      }
      return out;
    }

    expect(describe(9), describe(9));
    expect(describe(9), isNot(describe(10)));
  });

  test('each pattern appears alone the first time, between breathers', () {
    final generator = LevelGenerator(5, Pool<Obstacle>(Obstacle.new));
    final sequence = <String>[];
    for (var i = 0; i < 120; i++) {
      final chunk = Chunk();
      generator.fill(chunk);
      sequence.addAll(chunk.patterns.where((p) => p != 'runway'));
    }
    for (final pattern in LevelGenerator.patterns) {
      final first = sequence.indexOf(pattern.name);
      expect(first, greaterThan(0), reason: pattern.name);
      expect(sequence[first - 1], 'breather', reason: pattern.name);
      expect(sequence[first + 1], 'breather', reason: pattern.name);
    }
  });

  test('replaying the safe path flips gets through without a hit', () {
    for (final seed in [3, 1234]) {
      final run = RunController(seed: seed);
      final flips = <int>{};
      var pressed = -1;
      // About six minutes of play, deep into the speed cap.
      for (var i = 0; i < GameTuning.simHz * 360; i++) {
        for (final chunk in run.level.chunks) {
          flips.addAll(chunk.flipSteps);
        }
        if (flips.contains(run.steps) && run.steps != pressed) {
          pressed = run.steps;
          run.requestFlip();
        }
        final kills = run.scoring.badKills;
        run.step(_dt);
        // Kills never freeze the sim: the bullet keeps its momentum.
        if (run.scoring.badKills > kills) {
          expect(run.frozen, isFalse, reason: 'seed $seed');
        }
      }
      expect(run.obstacleHits, 0, reason: 'seed $seed');
      expect(run.scoring.goodHits, 0, reason: 'seed $seed');
      expect(run.scoring.badKills, greaterThan(10), reason: 'seed $seed');
      expect(run.isOver, isFalse);
      expect(run.speed, closeTo(GameTuning.maxSpeed, 1));
    }
  });

  test('flying straight into the level costs shields and ends the run', () {
    final run = RunController(seed: 8);
    for (var i = 0; i < GameTuning.simHz * 120 && !run.isOver; i++) {
      run.step(_dt);
    }
    expect(run.isOver, isTrue);
    expect(run.end, RunEnd.shieldsGone);
    expect(run.obstacleHits, GameTuning.startingShields);
  });

  test('chunks behind the bullet are recycled', () {
    final run = RunController(seed: 2);
    final flips = <int>{};
    for (var i = 0; i < GameTuning.simHz * 120; i++) {
      for (final chunk in run.level.chunks) {
        flips.addAll(chunk.flipSteps);
      }
      if (flips.contains(run.steps)) run.requestFlip();
      run.step(_dt);
    }
    expect(
      run.level.chunks.length,
      lessThanOrEqualTo(GameTuning.chunksAhead + 3),
    );
    expect(run.level.chunkPool.createdCount, lessThanOrEqualTo(6));
  });
}
