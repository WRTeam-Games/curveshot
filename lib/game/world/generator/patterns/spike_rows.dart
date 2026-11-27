import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// Rows of spikes on the floor and ceiling. Spikes that would touch the
/// safe path are left out, so rows break where the path dips.
class SpikeRowsPattern implements Pattern {
  /// Creates the pattern.
  const new();

  @override
  String get name => 'spikes';

  @override
  double get fromMeters => GameTuning.spikesFrom;

  @override
  double get weight => GameTuning.spikesWeight;

  @override
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  ) {
    const cell = GameTuning.spikeWidth;
    if (x1 - x0 < cell * 3) return;
    final rows = 2 + (p.density * 3).floor();
    for (var r = 0; r < rows; r++) {
      final ceiling = r.isOdd ? rng.chance(0.75) : rng.chance(0.35);
      final h = rng.range(GameTuning.spikeMinHeight, GameTuning.spikeMaxHeight);
      final count = (3 + rng.nextInt(4 + (p.density * 8).round())).clamp(
        2,
        ((x1 - x0) / cell).floor(),
      );
      final start = rng.range(x0, x1 - count * cell);
      final top = ceiling ? GameTuning.ceilingY : GameTuning.floorY - h;

      // Keep each run of consecutive clear cells as one obstacle.
      var runStart = -1;
      for (var i = 0; i <= count; i++) {
        var clear = false;
        if (i < count) {
          final probe = b.obtain()
            ..setRect(
              ObstacleKind.spikes,
              start + i * cell,
              top,
              cell,
              h,
              ceiling: ceiling,
            );
          clear = b.isClear(probe);
          b.discard(probe);
        }
        if (clear && runStart < 0) runStart = i;
        if (!clear && runStart >= 0) {
          b.tryAdd(
            b.obtain()..setRect(
              ObstacleKind.spikes,
              start + runStart * cell,
              top,
              (i - runStart) * cell,
              h,
              ceiling: ceiling,
            ),
          );
          runStart = -1;
        }
      }
    }
  }
}
