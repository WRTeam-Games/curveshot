import 'dart:math' as math;

import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/run/flip_input.dart';
import 'package:curveshot/game/world/level.dart';

/// Why a run ended.
enum RunEnd {
  /// Still going.
  none,

  /// The last shield was lost.
  shieldsGone,

  /// The player chose End run.
  quit,
}

/// Owns the state of one run and advances it one fixed step at a time.
///
/// Plain Dart: components read from it and forward input to it, but hold no
/// rules of their own. The run is endless; it ends only when the last shield
/// is lost or the player ends it.
class RunController {
  /// Creates a run for [seed].
  new({this.seed = 0})
    : bullet = BulletBody(),
      input = FlipInput(),
      level = Level(seed);

  /// Level seed for this run.
  final int seed;

  /// The player's bullet.
  final BulletBody bullet;

  /// Pending flip presses.
  final FlipInput input;

  /// The endless level.
  Level level;

  /// Simulated time since the run started, in seconds. Obstacles move with
  /// it, and it stops during hit-stop.
  double time = 0;

  /// Steps simulated since the run started.
  int steps = 0;

  /// Remaining hit-stop time in seconds. The sim is frozen while positive.
  double hitStop = 0;

  /// Number of gravity flips this run.
  int flips = 0;

  /// Shields left.
  int shields = GameTuning.startingShields;

  /// Obstacle hits so far (each costs a shield).
  int obstacleHits = 0;

  /// Remaining invulnerability after a hit, in seconds.
  double invulnerable = 0;

  /// Furthest distance reached, in meters.
  double bestDistance = 0;

  /// How the run ended, or [RunEnd.none] while it is going.
  RunEnd end = RunEnd.none;

  /// True once the run has ended.
  bool get isOver => end != RunEnd.none;

  /// Current forward speed in units/s.
  double get speed => speedAt(distanceMeters);

  /// Distance travelled in meters.
  double get distanceMeters =>
      (bullet.x - GameTuning.bulletStartX) / GameTuning.unitsPerMeter;

  /// True while a hit-stop freezes the sim.
  bool get frozen => hitStop > 0;

  /// Starts the run over on the same seed.
  void reset() {
    bullet.reset();
    input.clear();
    level = Level(seed);
    time = 0;
    steps = 0;
    hitStop = 0;
    flips = 0;
    shields = GameTuning.startingShields;
    obstacleHits = 0;
    invulnerable = 0;
    bestDistance = 0;
    end = RunEnd.none;
  }

  /// Queues a gravity flip for the next step.
  void requestFlip() {
    if (!isOver) input.press();
  }

  /// Ends the run by choice (pause menu).
  void quit() {
    if (!isOver) end = RunEnd.quit;
  }

  /// Advances the run by one fixed step of [dt] seconds.
  void step(double dt) {
    if (isOver) {
      bullet.hold();
      return;
    }
    if (hitStop > 0) {
      hitStop -= dt;
      bullet.hold();
      input.consume(dt, blocked: true);
      return;
    }
    if (input.consume(dt)) {
      bullet.flip();
      flips++;
    }
    bullet.step(dt, speed);
    time += dt;
    steps++;
    bestDistance = math.max(bestDistance, distanceMeters);
    level.update(bullet.x);

    if (invulnerable > 0) {
      invulnerable -= dt;
    } else if (_touchesObstacle()) {
      _onObstacleHit();
    }
  }

  bool _touchesObstacle() {
    final c = math.cos(bullet.angle);
    final s = math.sin(bullet.angle);
    return level.hitsCapsule(
      bullet.x - c * GameTuning.bulletBackExtent,
      bullet.y - s * GameTuning.bulletBackExtent,
      bullet.x + c * GameTuning.bulletFrontExtent,
      bullet.y + s * GameTuning.bulletFrontExtent,
      GameTuning.bulletRadius,
      t: time,
    );
  }

  void _onObstacleHit() {
    obstacleHits++;
    shields--;
    if (shields <= 0) {
      shields = 0;
      end = RunEnd.shieldsGone;
      return;
    }
    invulnerable = GameTuning.invulnerableTime;
    hitStop = GameTuning.shieldHitStop;
    bullet
      ..x -= GameTuning.knockback
      ..vy *= -0.4
      ..hold();
  }
}
