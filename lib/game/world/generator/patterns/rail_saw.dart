import 'dart:math' as math;

import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// Saw blades sliding back and forth on short rails. The whole rail stays
/// clear of the safe path, so the saw can never reach it.
class RailSawPattern implements Pattern {
  /// Creates the pattern.
  const new();

  static const int _tries = 8;

  @override
  String get name => 'saws';

  @override
  double get fromMeters => GameTuning.sawsFrom;

  @override
  double get weight => GameTuning.sawsWeight;

  @override
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  ) {
    final count = 2 + (p.density * 2).round();
    for (var s = 0; s < count; s++) {
      for (var attempt = 0; attempt < _tries; attempt++) {
        final r = rng.range(GameTuning.sawMinRadius, GameTuning.sawMaxRadius);
        final rail = rng.range(GameTuning.sawMinRail, GameTuning.sawMaxRail);
        final vertical = rng.chance(0.5);
        final railX = vertical ? 0.0 : rail;
        final railY = vertical ? rail : 0.0;
        final x = rng.range(x0 + r, x1 - r - railX);
        final (minY, maxY) = b.pathYRange(x, x + railX);
        final gap = b.required + r + rng.range(0, 90 * (1.2 - p.density));
        final above = rng.chance(0.5);
        // Start of the rail so the whole rail sits on one side of the path.
        var y = above ? minY - gap - railY : maxY + gap;
        final low = GameTuning.ceilingY + r * 0.5;
        final high = GameTuning.floorY - r * 0.5 - railY;
        if (high < low) continue;
        y = y.clamp(low, high);
        final o = b.obtain()
          ..kind = ObstacleKind.saw
          ..x = x
          ..y = y
          ..radius = r
          ..railX = railX
          ..railY = railY
          ..speed = rng.range(1.2, 2.4)
          ..phase = rng.range(0, 2 * math.pi);
        if (b.tryAdd(o)) break;
      }
    }
  }
}
