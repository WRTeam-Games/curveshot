import 'dart:math' as math;

import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// Spinning cogs in fixed spots, placed close above or below the safe path.
class SpinningCogPattern implements Pattern {
  /// Creates the pattern.
  const new();

  static const int _tries = 8;

  @override
  String get name => 'cogs';

  @override
  double get fromMeters => GameTuning.cogsFrom;

  @override
  double get weight => GameTuning.cogsWeight;

  @override
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  ) {
    final count = 2 + (p.density * 3).round();
    for (var c = 0; c < count; c++) {
      for (var attempt = 0; attempt < _tries; attempt++) {
        final r = rng.range(GameTuning.cogMinRadius, GameTuning.cogMaxRadius);
        final x = rng.range(x0 + r, x1 - r);
        final pathY = b.pathYAt(x);
        final offset = b.required + r + rng.range(0, 150 * (1.2 - p.density));
        var y = pathY + rng.sign() * offset;
        if (y - r < GameTuning.ceilingY || y + r > GameTuning.floorY) {
          y = pathY * 2 - y;
        }
        y = y.clamp(GameTuning.ceilingY + r * 0.4, GameTuning.floorY - r * 0.4);
        final o = b.obtain()
          ..kind = ObstacleKind.cog
          ..x = x
          ..y = y
          ..radius = r
          ..speed = rng.sign() * rng.range(1, GameTuning.cogMaxSpin)
          ..phase = rng.range(0, math.pi);
        if (b.tryAdd(o)) break;
      }
    }
  }
}
