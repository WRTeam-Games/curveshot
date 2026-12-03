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

/// Share of targets and bad guys caught when one safe-path flip comes
/// [error] (a fraction of the time since the previous flip) early or late
/// and every other flip is on time. Counts actors between that flip and
/// the one after next, where the mistimed tap still matters.
({double targets, double badGuys}) _caught(double error) {
  var targets = 0;
  var targetHits = 0;
  var bad = 0;
  var badHits = 0;
  for (final seed in [1, 2, 3]) {
    final generator = LevelGenerator(
      seed,
      Pool<Obstacle>(Obstacle.new),
      actorPool: Pool<Actor>(Actor.new),
    );
    final flips = <int>[];
    final actors = <Actor>[];
    for (var i = 0; i < 12; i++) {
      final chunk = Chunk();
      generator.fill(chunk);
      flips.addAll(chunk.flipSteps);
      actors.addAll(
        chunk.actors.where(
          (a) => a.kind == ActorKind.target || a.kind == ActorKind.badGuy,
        ),
      );
    }
    flips.sort();
    for (var k = 1; k + 2 < flips.length; k++) {
      for (final sign in [-1, 1]) {
        final gap = flips[k] - flips[k - 1];
        final moved = math.max(
          flips[k - 1] + 1,
          flips[k] + sign * (gap * error).round(),
        );
        final pressed = {...flips}
          ..remove(flips[k])
          ..add(moved);
        final from = math.min(flips[k], moved);
        final body = BulletBody();
        final seen = <Actor>{};
        final hit = <Actor>{};
        for (var step = 0; step <= flips[k + 2]; step++) {
          if (pressed.contains(step)) body.flip();
          body.step(_dt, speedAt(body.x / GameTuning.unitsPerMeter));
          if (step < from) continue;
          final c = math.cos(body.angle);
          final s = math.sin(body.angle);
          final ax = body.x - c * GameTuning.bulletBackExtent;
          final ay = body.y - s * GameTuning.bulletBackExtent;
          final bx = body.x + c * GameTuning.bulletFrontExtent;
          final by = body.y + s * GameTuning.bulletFrontExtent;
          for (final a in actors) {
            if ((a.centerX - body.x).abs() > 60) continue;
            seen.add(a);
            if (a.hitsCapsule(ax, ay, bx, by, GameTuning.bulletRadius)) {
              hit.add(a);
            }
          }
        }
        for (final a in seen) {
          final caught = hit.contains(a);
          if (a.kind == ActorKind.target) {
            targets++;
            if (caught) targetHits++;
          } else {
            bad++;
            if (caught) badHits++;
          }
        }
      }
    }
  }
  return (targets: targetHits / targets, badGuys: badHits / bad);
}

void main() {
  test('a tap 10% early or late still catches most targets and bad guys', () {
    final r = _caught(0.1);
    expect(r.targets, greaterThanOrEqualTo(0.88));
    expect(r.badGuys, greaterThanOrEqualTo(0.9));
  });

  test('a tap 5% off catches almost everything', () {
    final r = _caught(0.05);
    expect(r.targets, greaterThanOrEqualTo(0.95));
    expect(r.badGuys, greaterThanOrEqualTo(0.95));
  });

  test('good guys get no extra reach', () {
    final a = Actor()..standAt(ActorKind.goodGuy, 500, ceiling: false);
    final y = a.y - GameTuning.bulletRadius - 1;
    expect(a.hitsCapsule(480, y, 520, y, GameTuning.bulletRadius), isFalse);
  });

  test('a target is drawn touching the bullet at the moment of the catch', () {
    final a = Actor()..floatAt(ActorKind.target, 500, 300);
    final reach =
        ActorKind.target.width / 2 +
        GameTuning.bulletRadius +
        GameTuning.targetHitAssist;
    final y = 300 + reach + 0.01;
    a.magnetTo(480, y, 520, y);
    expect(y - a.drawY, closeTo(a.w / 2 + GameTuning.bulletRadius, 0.1));
    a.magnetTo(
      480,
      300 + reach + GameTuning.targetMagnetRange,
      520,
      300 + reach + GameTuning.targetMagnetRange,
    );
    expect(a.drawY, 300);
  });
}
