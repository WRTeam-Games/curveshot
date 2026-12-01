import 'dart:math' as math;

import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/run/run_controller.dart';
import 'package:flutter_test/flutter_test.dart';

const double _dt = 1 / GameTuning.simHz;

void main() {
  group('BulletBody', () {
    test('falls and gets clamped on the floor', () {
      final body = BulletBody();
      for (var i = 0; i < 240; i++) {
        body.step(_dt, GameTuning.startSpeed);
      }
      expect(body.contact, SurfaceContact.floor);
      expect(body.y, GameTuning.floorY - GameTuning.bulletRadius);
      expect(body.vy, 0);
      expect(body.angle.abs(), lessThan(0.01));
    });

    test('flip keeps vertical speed', () {
      final body = BulletBody();
      for (var i = 0; i < 20; i++) {
        body.step(_dt, GameTuning.startSpeed);
      }
      final vyBefore = body.vy;
      expect(vyBefore, greaterThan(0));
      body.flip();
      expect(body.vy, vyBefore);
      body.step(_dt, GameTuning.startSpeed);
      expect(body.vy, lessThan(vyBefore));
      expect(body.vy, greaterThan(0));
    });

    test('vertical speed is capped', () {
      final body = BulletBody(floorY: 1000000000);
      for (var i = 0; i < 1000; i++) {
        body.step(_dt, GameTuning.startSpeed);
      }
      expect(body.vy, GameTuning.maxFallSpeed);
    });

    test('crosses half the screen from rest in about 0.66 s', () {
      final body = BulletBody(floorY: 1000000000);
      final startY = body.y;
      var t = 0.0;
      while (body.y - startY < GameTuning.worldHeight / 2) {
        body.step(_dt, GameTuning.startSpeed);
        t += _dt;
      }
      expect(t, closeTo(0.66, 0.06));
    });

    test('lands flat on the floor instead of nose-first', () {
      final body = BulletBody();
      var steepest = 0.0;
      for (var i = 0; i < 240; i++) {
        body.step(_dt, GameTuning.startSpeed);
        steepest = math.max(steepest, body.angle);
        // The nose never points into the floor more than the room allows.
        final room = GameTuning.floorY - GameTuning.bulletRadius - body.y;
        expect(
          math.sin(body.angle),
          lessThanOrEqualTo(room / GameTuning.landingFlare + 1e-9),
        );
      }
      expect(steepest, greaterThan(0.5), reason: 'it did dive in mid-air');
      expect(body.contact, SurfaceContact.floor);
      expect(body.angle, 0);
    });

    test('reaches the ceiling after a flip', () {
      final body = BulletBody()..flip();
      for (var i = 0; i < 240; i++) {
        body.step(_dt, GameTuning.startSpeed);
      }
      expect(body.contact, SurfaceContact.ceiling);
      expect(body.y, GameTuning.ceilingY + GameTuning.bulletRadius);
    });
  });

  group('RunController', () {
    List<double> simulate(List<int> flipSteps, int totalSteps) {
      final run = RunController(seed: 1);
      for (var i = 0; i < totalSteps; i++) {
        if (flipSteps.contains(i)) run.requestFlip();
        run.step(_dt);
      }
      return [run.bullet.x, run.bullet.y, run.bullet.vy, run.bullet.angle];
    }

    test('stepping is deterministic', () {
      const flips = [30, 75, 90, 200, 260, 400];
      expect(simulate(flips, 600), simulate(flips, 600));
    });

    test('hit-stop freezes the bullet and buffers a tap briefly', () {
      final run = RunController()..step(_dt);
      final x = run.bullet.x;
      run
        ..hitStop = 0.05
        ..requestFlip();
      for (var i = 0; i < 6; i++) {
        run.step(_dt);
      }
      expect(run.bullet.x, x);
      expect(run.input.pending, 1);
      for (var i = 0; i < 4; i++) {
        run.step(_dt);
      }
      expect(run.flips, 1);
    });

    test('a tap buffered past the window is dropped', () {
      final run = RunController()
        ..hitStop = 0.2
        ..requestFlip();
      for (var i = 0; i < 30; i++) {
        run.step(_dt);
      }
      expect(run.flips, 0);
    });

    test('the run opens with a fast launch', () {
      final run = RunController();
      for (var i = 0; i < GameTuning.simHz; i++) {
        run.step(_dt);
      }
      // The launch makes the first second faster than the base speed.
      const base = GameTuning.startSpeed / GameTuning.unitsPerMeter;
      expect(run.distanceMeters, greaterThan(base * 1.4));
      expect(run.distanceMeters, lessThan(base * (1 + GameTuning.launchBoost)));
    });
  });
}
