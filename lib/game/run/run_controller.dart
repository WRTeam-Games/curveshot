import 'dart:math' as math;

import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/run/flip_input.dart';
import 'package:curveshot/game/run/run_events.dart';
import 'package:curveshot/game/run/scoring.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/level.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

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

  /// Score, combo and stats.
  final Scoring scoring = Scoring();

  /// Events from the last frame's steps, for effects, sound and the HUD.
  /// The game clears it after reading.
  final RunEvents events = RunEvents();

  /// Milestones passed so far.
  int milestones = 0;

  /// Near misses so far.
  int nearMisses = 0;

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
    milestones = 0;
    nearMisses = 0;
    _nearObstacle = null;
    scoring.reset();
    events.clear();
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
      events.push(RunEventType.flip, bullet.x, bullet.y, bullet.gravityDir);
    }
    bullet.step(dt, speed);
    time += dt;
    steps++;
    bestDistance = math.max(bestDistance, distanceMeters);
    scoring
      ..addDistance(bestDistance)
      ..tick(dt);
    final reached = (bestDistance / GameTuning.milestoneMeters).floor();
    if (reached > milestones) {
      milestones = reached;
      events.push(RunEventType.milestone, bullet.x, bullet.y, reached);
    }
    level.update(bullet.x);
    _updateCapsule();

    final actor = level.actorHit(_ax, _ay, _bx, _by, GameTuning.bulletRadius);
    if (actor != null) _onActorHit(actor);

    if (invulnerable > 0) {
      invulnerable -= dt;
      _nearObstacle = null;
    } else if (level.hitsCapsule(
      _ax,
      _ay,
      _bx,
      _by,
      GameTuning.bulletRadius,
      t: time,
    )) {
      _nearObstacle = null;
      _onObstacleHit();
    } else {
      _checkNearMiss();
    }
  }

  Obstacle? _nearObstacle;

  /// Awards a near miss once the bullet has skimmed past an obstacle and
  /// left its range without touching it.
  void _checkNearMiss() {
    final near = level.obstacleNear(
      _ax,
      _ay,
      _bx,
      _by,
      GameTuning.bulletRadius + GameTuning.nearMissGap,
      t: time,
    );
    final previous = _nearObstacle;
    if (previous != null && !identical(near, previous)) {
      nearMisses++;
      final points = scoring.nearMiss();
      events.push(RunEventType.nearMiss, bullet.x, bullet.y, points);
    }
    _nearObstacle = near;
  }

  double _ax = 0;
  double _ay = 0;
  double _bx = 0;
  double _by = 0;

  /// Back end of the bullet's capsule core after the last step.
  double get capsuleAX => _ax;

  /// Back end of the bullet's capsule core after the last step.
  double get capsuleAY => _ay;

  /// Nose end of the bullet's capsule core after the last step.
  double get capsuleBX => _bx;

  /// Nose end of the bullet's capsule core after the last step.
  double get capsuleBY => _by;

  void _updateCapsule() {
    final c = math.cos(bullet.angle);
    final s = math.sin(bullet.angle);
    _ax = bullet.x - c * GameTuning.bulletBackExtent;
    _ay = bullet.y - s * GameTuning.bulletBackExtent;
    _bx = bullet.x + c * GameTuning.bulletFrontExtent;
    _by = bullet.y + s * GameTuning.bulletFrontExtent;
  }

  void _onActorHit(Actor a) {
    a.alive = false;
    final comboBefore = scoring.combo;
    final int points;
    final RunEventType type;
    switch (a.kind) {
      case ActorKind.badGuy:
        points = scoring.badGuyKilled();
        // No hit-stop: the bullet tears straight through at full speed.
        type = RunEventType.badKill;
      case ActorKind.goodGuy:
        points = scoring.goodGuyHit();
        type = RunEventType.goodHit;
      case ActorKind.target:
        points = scoring.targetHit();
        type = RunEventType.propBreak;
      case ActorKind.crate ||
          ActorKind.barrel ||
          ActorKind.glass ||
          ActorKind.bottles:
        points = scoring.propBroken(a.kind.propPoints);
        type = RunEventType.propBreak;
    }
    // A caught target bursts where it is drawn: pulled into the bullet.
    var ex = a.centerX;
    var ey = a.centerY;
    if (a.kind == ActorKind.target) {
      a.magnetTo(_ax, _ay, _bx, _by);
      ex = a.drawX;
      ey = a.drawY;
    }
    events.push(type, ex, ey, points)
      ?..actorKind = a.kind.index
      ..onCeiling = a.onCeiling;
    if (scoring.combo > comboBefore && scoring.combo > 1) {
      events.push(RunEventType.comboUp, ex, ey, scoring.combo);
    }
  }

  void _onObstacleHit() {
    obstacleHits++;
    scoring.obstacleHit();
    events.push(RunEventType.obstacleHit, bullet.x, bullet.y, shields - 1);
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
