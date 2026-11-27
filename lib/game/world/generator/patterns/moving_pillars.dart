import 'dart:math' as math;

import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

/// Pillars that rise and fall on a sine wave. Their highest reach stays
/// clear of the safe path.
class MovingPillarsPattern implements Pattern {
  /// Creates the pattern.
  const new();

  @override
  String get name => 'pillars';

  @override
  double get fromMeters => GameTuning.pillarsFrom;

  @override
  double get weight => GameTuning.pillarsWeight;

  @override
  void build(
    ChunkBuilder b,
    double x0,
    double x1,
    SeededRng rng,
    DifficultyParams p,
  ) {
    const w = GameTuning.pillarWidth;
    final count = 2 + (p.density * 3).round();
    final spacing = (x1 - x0) / count;
    final req = b.required;
    for (var i = 0; i < count; i++) {
      final x = x0 + spacing * i + rng.range(0, spacing - w);
      final (minY, maxY) = b.pathYRange(x - req, x + w + req);
      var ceiling = rng.chance(0.5);
      // Room between the surface and the path on each side.
      final roomBelow = GameTuning.floorY - maxY - req;
      final roomAbove = minY - req - GameTuning.ceilingY;
      var room = ceiling ? roomAbove : roomBelow;
      if (room < GameTuning.pillarMinHeight + 2 * GameTuning.pillarMinTravel) {
        ceiling = !ceiling;
        room = ceiling ? roomAbove : roomBelow;
      }
      final maxTravel = math.min(
        GameTuning.pillarMaxTravel,
        (room - GameTuning.pillarMinHeight) / 2,
      );
      if (maxTravel < GameTuning.pillarMinTravel) continue;
      final travel = rng.range(GameTuning.pillarMinTravel, maxTravel);
      final reachSlack = (1 - p.density) * 60;
      final h = math.max(
        GameTuning.pillarMinHeight + travel,
        room - travel - rng.range(0, reachSlack),
      );
      final o = b.obtain()
        ..kind = ObstacleKind.pillar
        ..x = x
        ..w = w
        ..h = h
        ..travel = travel
        ..onCeiling = ceiling
        ..speed = rng.range(1.3, 2.6)
        ..phase = rng.range(0, 2 * math.pi);
      b.tryAdd(o);
    }
  }
}
