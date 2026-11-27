import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// Floor and ceiling close in around the safe path, tightest at the end.
class NarrowingTunnelPattern implements Pattern {
  /// Creates the pattern.
  const new();

  static const double _minPiece = 12;

  @override
  String get name => 'tunnel';

  @override
  double get fromMeters => GameTuning.tunnelFrom;

  @override
  double get weight => GameTuning.tunnelWeight;

  @override
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  ) {
    const w = GameTuning.tunnelBlockWidth;
    final blocks = ((x1 - x0) / w).floor();
    final req = b.required;
    final loose = (1 - p.density) * 40;
    for (var i = 0; i < blocks; i++) {
      final x = x0 + i * w;
      final progress = blocks <= 1 ? 1.0 : i / (blocks - 1);
      final extra = GameTuning.tunnelMouthExtra * (1 - progress) + loose;
      final (minY, maxY) = b.pathYRange(x - req, x + w + req);
      final top = minY - req - extra;
      final bottom = maxY + req + extra;
      if (top - GameTuning.ceilingY >= _minPiece) {
        b.tryAdd(
          b.obtain()..setRect(
            ObstacleKind.block,
            x,
            GameTuning.ceilingY,
            w,
            top - GameTuning.ceilingY,
            ceiling: true,
          ),
        );
      }
      if (GameTuning.floorY - bottom >= _minPiece) {
        b.tryAdd(
          b.obtain()..setRect(
            ObstacleKind.block,
            x,
            bottom,
            w,
            GameTuning.floorY - bottom,
          ),
        );
      }
    }
  }
}
