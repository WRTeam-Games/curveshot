import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/chunk.dart';
import 'package:curveshot/game/world/generator/actor_placer.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';
import 'package:curveshot/game/world/generator/patterns/breather.dart';
import 'package:curveshot/game/world/generator/patterns/moving_pillars.dart';
import 'package:curveshot/game/world/generator/patterns/narrowing_tunnel.dart';
import 'package:curveshot/game/world/generator/patterns/pattern.dart';
import 'package:curveshot/game/world/generator/patterns/rail_saw.dart';
import 'package:curveshot/game/world/generator/patterns/spike_rows.dart';
import 'package:curveshot/game/world/generator/patterns/spinning_cog.dart';
import 'package:curveshot/game/world/generator/patterns/wall_gap.dart';
import 'package:curveshot/game/world/generator/safe_path.dart';
import 'package:curveshot/game/world/obstacles/obstacle.dart';

class _Segment {
  const new(this.pattern, {this.width});
  final Pattern pattern;
  final double? width;
}

/// Builds the endless level one chunk at a time from a seed.
///
/// The same seed always gives the same level. Each chunk's obstacles are
/// placed around a safe path simulated with the real bullet physics, so no
/// chunk is ever impossible.
class LevelGenerator {
  /// Creates a generator for [seed], drawing obstacles from [obstaclePool].
  new(this.seed, this.obstaclePool, {Pool<Actor>? actorPool})
    : actorPool = actorPool ?? Pool<Actor>(Actor.new),
      _rng = SeededRng(seed),
      _path = SafePathSimulator(SeededRng(seed ^ 0x5AFE9A7));

  /// Level seed.
  final int seed;

  /// Where obstacles come from and go back to.
  final Pool<Obstacle> obstaclePool;

  /// Where stickmen and props come from and go back to.
  final Pool<Actor> actorPool;

  final List<double> _breathers = [];

  /// Every pattern that places obstacles, in unlock order.
  static const List<Pattern> patterns = [
    SpikeRowsPattern(),
    WallGapPattern(),
    NarrowingTunnelPattern(),
    SpinningCogPattern(),
    RailSawPattern(),
    MovingPillarsPattern(),
  ];

  static const Pattern _breather = BreatherPattern();

  /// Safe-path margin kept on each side of a chunk, shared with neighbours.
  static const double pathMargin = 520;

  final SeededRng _rng;
  final SafePathSimulator _path;
  final Set<String> _introduced = {};
  final List<_Segment> _queue = [];
  int _index = 0;
  int _sinceBreather = 0;
  String _last = '';

  // The first chunk reaches back past the left edge of the screen.
  double _nextStart = GameTuning.bulletStartX - 800;

  /// Fills [chunk] as the next chunk of the level.
  void fill(Chunk chunk) {
    chunk
      ..index = _index++
      ..startX = _nextStart
      ..endX = _nextStart + GameTuning.chunkWidth
      ..obstacles.clear()
      ..actors.clear()
      ..patterns.clear()
      ..flipSteps.clear();
    _nextStart = chunk.endX;

    // Safe path through the chunk and a margin either side.
    _path
      ..simulateTo(chunk.endX + pathMargin)
      ..flipsIn(chunk.startX, chunk.endX, chunk.flipSteps);
    chunk.pathCount = _path.copyRange(
      chunk.startX - pathMargin,
      chunk.endX + pathMargin,
      chunk.pathX,
      chunk.pathY,
      outLo: chunk.pathLo,
      outHi: chunk.pathHi,
    );
    _path.dropBefore(chunk.endX - pathMargin);

    final params = difficultyAt(
      (chunk.startX + GameTuning.chunkWidth / 2 - GameTuning.bulletStartX) /
          GameTuning.unitsPerMeter,
    );
    chunk.clearance = params.clearance;
    final builder = ChunkBuilder(chunk, params, obstaclePool);

    var x = chunk.startX;
    const runwayEnd = GameTuning.bulletStartX + GameTuning.runwayWidth;
    if (x < runwayEnd) {
      x = runwayEnd;
      chunk.patterns.add('runway');
    }
    while (chunk.endX - x > GameTuning.segmentMinWidth * 0.5) {
      final segment = _nextSegment(params);
      var width =
          segment.width ??
          _rng.range(GameTuning.segmentMinWidth, GameTuning.segmentMaxWidth);
      if (chunk.endX - (x + width) < GameTuning.segmentMinWidth * 0.5) {
        width = chunk.endX - x;
      }
      if (x + width > chunk.endX) width = chunk.endX - x;
      segment.pattern.build(builder, x, x + width, _rng, params);
      chunk.patterns.add(segment.pattern.name);
      if (identical(segment.pattern, _breather)) {
        _breathers
          ..add(x)
          ..add(x + width);
      }
      x += width;
    }
    final start = chunk.startX < runwayEnd ? runwayEnd : chunk.startX;
    if (start < chunk.endX) {
      ActorPlacer(builder, actorPool, _rng).place(start, _breathers);
    }
    _breathers.clear();
  }

  _Segment _nextSegment(DifficultyParams params) {
    if (_queue.isNotEmpty) return _queue.removeAt(0);

    // A pattern appears alone the first time, between two breathers.
    for (final pattern in patterns) {
      if (params.allows(pattern.fromMeters) &&
          !_introduced.contains(pattern.name)) {
        _introduced.add(pattern.name);
        _sinceBreather = 0;
        _queue
          ..add(_Segment(pattern))
          ..add(
            const _Segment(_breather, width: GameTuning.introBreatherWidth),
          );
        return const _Segment(_breather, width: GameTuning.introBreatherWidth);
      }
    }

    if (_sinceBreather >= GameTuning.segmentsPerBreather) {
      _sinceBreather = 0;
      return const _Segment(_breather);
    }
    _sinceBreather++;

    var total = 0.0;
    for (final pattern in patterns) {
      if (params.allows(pattern.fromMeters)) total += _weight(pattern);
    }
    var pick = _rng.range(0, total);
    for (final pattern in patterns) {
      if (!params.allows(pattern.fromMeters)) continue;
      pick -= _weight(pattern);
      if (pick <= 0) {
        _last = pattern.name;
        return _Segment(pattern);
      }
    }
    return _Segment(patterns.first);
  }

  // The same pattern twice in a row is half as likely.
  double _weight(Pattern p) => p.name == _last ? p.weight * 0.5 : p.weight;
}
