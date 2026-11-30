import 'dart:math' as math;

import 'package:curveshot/core/math/easing.dart';
import 'package:curveshot/core/tuning.dart';

/// Gameplay parameters at one point of a run.
class DifficultyParams {
  /// Creates a parameter set.
  const new({
    required this.distanceMeters,
    required this.speed,
    required this.clearance,
    required this.density,
  });

  /// Distance these parameters were computed for.
  final double distanceMeters;

  /// Forward speed in units/s.
  final double speed;

  /// Gap kept between the safe path and obstacles, past the bullet's reach.
  /// Never below [GameTuning.minClearance].
  final double clearance;

  /// How busy patterns are, from 0 to 1.
  final double density;

  /// True when a pattern unlocked at [fromMeters] may appear.
  bool allows(double fromMeters) => distanceMeters >= fromMeters;
}

/// Ease-out curve from 0 to 1 over [0, span], flat afterwards.
double _easeOut(double x, double span) {
  final t = (x / span).clamp(0.0, 1.0);
  return 1 - math.pow(1 - t, 1.7).toDouble();
}

/// Forward speed at [distanceMeters]. The run opens fast (the bullet was
/// just fired), eases off over the first few meters, then rises little by
/// little to [GameTuning.maxSpeed]. Allocation-free, so it runs every step.
double speedAt(double distanceMeters) {
  final d = math.max(0, distanceMeters).toDouble();
  final ramp = lerpDouble(
    GameTuning.startSpeed,
    GameTuning.maxSpeed,
    _easeOut(d, GameTuning.speedRampMeters),
  );
  final launch =
      GameTuning.startSpeed *
      GameTuning.launchBoost *
      math.exp(-d / GameTuning.launchFadeMeters);
  return math.min(GameTuning.maxSpeed * 1.15, ramp + launch);
}

/// Every difficulty parameter at [distanceMeters]. Pure function.
///
/// After the speed cap, difficulty keeps rising only through density and
/// pattern mix; clearance never goes below [GameTuning.minClearance].
DifficultyParams difficultyAt(double distanceMeters) {
  final d = math.max(0, distanceMeters).toDouble();
  final clearance = lerpDouble(
    GameTuning.startClearance,
    GameTuning.minClearance,
    smoothstep(0, GameTuning.clearanceRampMeters, d),
  );
  final density =
      GameTuning.startDensity +
      (1 - GameTuning.startDensity) *
          (1 - math.exp(-d / GameTuning.densityRampMeters));
  return DifficultyParams(
    distanceMeters: d,
    speed: speedAt(d),
    clearance: math.max(GameTuning.minClearance, clearance),
    density: density.clamp(0.0, 1.0),
  );
}
