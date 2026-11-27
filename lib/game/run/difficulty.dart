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

/// Forward speed at [distanceMeters]. Rises little by little, then caps at
/// [GameTuning.maxSpeed]. Allocation-free, so it runs every sim step.
double speedAt(double distanceMeters) => lerpDouble(
  GameTuning.startSpeed,
  GameTuning.maxSpeed,
  _easeOut(math.max(0, distanceMeters), GameTuning.speedRampMeters),
);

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
