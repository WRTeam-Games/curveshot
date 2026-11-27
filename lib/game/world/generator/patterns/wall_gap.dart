import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// Floor-to-ceiling walls with a gap that follows the safe path.
class WallGapPattern implements Pattern {
  /// Creates the pattern.
  const new();

  static const double _minPiece = 16;

  @override
  String get name => 'walls';

  @override
  double get fromMeters => GameTuning.wallsFrom;

  @override
  double get weight => GameTuning.wallsWeight;

  @override
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  ) {
    final walls = 2 + (p.density * 2.4).floor();
    final spacing = (x1 - x0) / walls;
    for (var i = 0; i < walls; i++) {
      final t = rng.range(
        GameTuning.wallMinThickness,
        GameTuning.wallMaxThickness,
      );
      final x = x0 + spacing * i + rng.range(0, spacing - t);
      final req = b.required;
      final (minY, maxY) = b.pathYRange(x - req, x + t + req);
      final slack = (1 - p.density) * 70;
      final gapTop = minY - req - rng.range(0, slack);
      final gapBottom = maxY + req + rng.range(0, slack);

      if (gapTop - GameTuning.ceilingY >= _minPiece) {
        b.tryAdd(
          b.obtain()..setRect(
            ObstacleKind.block,
            x,
            GameTuning.ceilingY,
            t,
            gapTop - GameTuning.ceilingY,
            ceiling: true,
          ),
        );
      }
      if (GameTuning.floorY - gapBottom >= _minPiece) {
        b.tryAdd(
          b.obtain()..setRect(
            ObstacleKind.block,
            x,
            gapBottom,
            t,
            GameTuning.floorY - gapBottom,
          ),
        );
      }
    }
  }
}
