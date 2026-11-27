import 'package:curveshot/core/rng.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';

/// A way of filling a stretch of a chunk with obstacles.
abstract class Pattern {
  /// Short name for debugging and tests.
  String get name;

  /// Distance in meters before this pattern may appear.
  double get fromMeters;

  /// Relative chance of being picked.
  double get weight;

  /// Fills `[x0, x1)` of the chunk. Must place obstacles only through
  /// [ChunkBuilder.tryAdd] so the safe path stays clear.
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  );
}
