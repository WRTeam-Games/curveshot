import 'dart:math' as math;

import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/chunk.dart';
import 'package:curveshot/game/world/generator/level_generator.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';
import 'package:flutter_test/flutter_test.dart';

const double _dt = 1 / GameTuning.simHz;

/// Flies the run with one safe-path flip [error] (a fraction of the time
/// since the flip before) early or late and every other flip on time, and
/// counts the floating pickups placed after that flip (until the next one)
/// and the bad guys up to the flip after next, and how many get hit.
({int floating, int floatingHits, int bad, int badHits}) _fly(
  int seed,
  double error,
) {
  final generator = LevelGenerator(
    seed,
    Pool<Obstacle>(Obstacle.new),
    actorPool: Pool<Actor>(Actor.new),
  );
  final flips = <int>[];
  final actors = <Actor>[];
  for (var i = 0; i < 14; i++) {
    final chunk = Chunk();
    generator.fill(chunk);
    flips.addAll(chunk.flipSteps);
    actors.addAll(chunk.actors.where((a) => a.kind != ActorKind.goodGuy));
  }
  flips.sort();
  var floating = 0;
  var floatingHits = 0;
  var bad = 0;
  var badHits = 0;
  for (var k = 0; k + 2 < flips.length; k++) {
    final prev = k == 0 ? 0 : flips[k - 1];
    final shift = ((flips[k] - prev) * error).round();
    if (shift == 0) continue;
    for (final sign in [-1, 1]) {
      final pressed = {...flips}
        ..remove(flips[k])
        ..add(flips[k] + sign * shift);
      final from = flips[k] - shift;
      final body = BulletBody();
      var fromX = double.infinity;
      var nextX = double.infinity;
      final hit = <Actor>{};
      for (var step = 0; step <= flips[k + 2]; step++) {
        if (pressed.contains(step)) body.flip();
        body.step(_dt, speedAt(body.x / GameTuning.unitsPerMeter));
        if (step == from) fromX = body.x;
        if (step == flips[k + 1]) nextX = body.x;
        if (step < from) continue;
        final c = math.cos(body.angle);
        final s = math.sin(body.angle);
        final ax = body.x - c * GameTuning.bulletBackExtent;
        final ay = body.y - s * GameTuning.bulletBackExtent;
        final bx = body.x + c * GameTuning.bulletFrontExtent;
        final by = body.y + s * GameTuning.bulletFrontExtent;
        for (final a in actors) {
          if ((a.centerX - body.x).abs() > 80) continue;
          if (a.hitsCapsule(ax, ay, bx, by, GameTuning.bulletRadius)) {
            hit.add(a);
          }
        }
      }
      for (final a in actors) {
        if (a.kind.isFloating) {
          if (a.centerX < fromX || a.centerX > nextX) continue;
          floating++;
          if (hit.contains(a)) floatingHits++;
        } else if (a.kind == ActorKind.badGuy) {
          if (a.centerX < fromX || a.centerX > body.x) continue;
          bad++;
          if (hit.contains(a)) badHits++;
        }
      }
    }
  }
  return (
    floating: floating,
    floatingHits: floatingHits,
    bad: bad,
    badHits: badHits,
  );
}

void main() {
  test('a tap 10% early or late still hits every target after it', () {
    var floating = 0;
    var floatingHits = 0;
    var bad = 0;
    var badHits = 0;
    for (final seed in [1, 2, 3, 4]) {
      final r = _fly(seed, GameTuning.targetTimingSlack);
      floating += r.floating;
      floatingHits += r.floatingHits;
      bad += r.bad;
      badHits += r.badHits;
    }
    expect(floating, greaterThan(100));
    expect(floatingHits, floating);
    // Bad guys stand on surfaces; their small catch reach covers most.
    expect(badHits / bad, greaterThanOrEqualTo(0.9));
  });

  test('every chunk past the runway still gets targets', () {
    final generator = LevelGenerator(
      11,
      Pool<Obstacle>(Obstacle.new),
      actorPool: Pool<Actor>(Actor.new),
    );
    var targets = 0;
    const chunks = 60;
    for (var i = 0; i < chunks; i++) {
      final chunk = Chunk();
      generator.fill(chunk);
      targets += chunk.actors.where((a) => a.kind == ActorKind.target).length;
    }
    expect(targets / chunks, greaterThan(2.3));
  });

  test('targets and good guys get no extra reach', () {
    expect(ActorKind.target.hitAssist, 0);
    expect(ActorKind.shield.hitAssist, 0);
    final a = Actor()..standAt(ActorKind.goodGuy, 500, ceiling: false);
    final y = a.y - GameTuning.bulletRadius - 1;
    expect(a.hitsCapsule(480, y, 520, y, GameTuning.bulletRadius), isFalse);
  });
}
