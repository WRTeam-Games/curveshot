import 'package:curveshot/core/rng.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';

/// Open space that gives the pace a rhythm. Stickmen and props arrive here
/// in M3.
class BreatherPattern implements Pattern {
  /// Creates the pattern.
  const new();

  @override
  String get name => 'breather';

  @override
  double get fromMeters => 0;

  @override
  double get weight => 0;

  @override
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  ) {}
}
