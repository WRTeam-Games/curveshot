import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/run/flip_input.dart';

/// Owns the state of one run and advances it one fixed step at a time.
///
/// Plain Dart: components read from it and forward input to it, but hold no
/// rules of their own.
class RunController {
  /// Creates a run with an optional [seed].
  new({this.seed = 0}) : bullet = BulletBody(), input = FlipInput();

  /// Level seed for this run.
  final int seed;

  /// The player's bullet.
  final BulletBody bullet;

  /// Pending flip presses.
  final FlipInput input;

  /// Simulated time since the run started, in seconds.
  double time = 0;

  /// Steps simulated since the run started.
  int steps = 0;

  /// Remaining hit-stop time in seconds. The sim is frozen while positive.
  double hitStop = 0;

  /// Number of gravity flips this run.
  int flips = 0;

  /// Current forward speed in units/s.
  double get speed => GameTuning.startSpeed;

  /// Distance travelled in meters.
  double get distanceMeters =>
      (bullet.x - GameTuning.bulletStartX) / GameTuning.unitsPerMeter;

  /// True while a hit-stop freezes the sim.
  bool get frozen => hitStop > 0;

  /// Starts the run over.
  void reset() {
    bullet.reset();
    input.clear();
    time = 0;
    steps = 0;
    hitStop = 0;
    flips = 0;
  }

  /// Queues a gravity flip for the next step.
  void requestFlip() => input.press();

  /// Advances the run by one fixed step of [dt] seconds.
  void step(double dt) {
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
  }
}
