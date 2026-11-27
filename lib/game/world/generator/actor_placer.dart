import 'dart:math' as math;

import 'package:curveshot/core/math/easing.dart';
import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';

/// Places stickmen and props in a chunk after its obstacles.
///
/// Bad guys go where the safe path rides close to a surface (rewarding to
/// hit). Good guys go near it but never on it, so following the safe path
/// never forces a penalty. Props sit anywhere free; target boards float on
/// the path. Actors never overlap obstacles or each other.
class ActorPlacer {
  /// Creates a placer for [b]'s chunk.
  new(this.b, this._pool, this._rng);

  /// The chunk being filled.
  final ChunkBuilder b;
  final Pool<Actor> _pool;
  final SeededRng _rng;

  static const int _tries = 10;
  static const double _gap = 14;
  static const List<ActorKind> _props = [
    ActorKind.crate,
    ActorKind.barrel,
    ActorKind.glass,
    ActorKind.bottles,
    ActorKind.target,
  ];

  /// Fills `[startX, chunk.endX)`. [breathers] holds pairs of x ranges that
  /// get extra actors.
  void place(double startX, List<double> breathers) {
    final p = b.params;
    final d = p.density;
    final endX = b.chunk.endX;
    final bad = lerpDouble(
      GameTuning.badGuysStart,
      GameTuning.badGuysMax,
      d,
    ).round();
    final good = lerpDouble(
      GameTuning.goodGuysStart,
      GameTuning.goodGuysMax,
      d,
    ).round();
    final props = lerpDouble(
      GameTuning.propsStart,
      GameTuning.propsMax,
      d,
    ).round();
    for (var i = 0; i < bad; i++) {
      _badGuy(startX, endX);
    }
    for (var i = 0; i < good; i++) {
      _goodGuy(startX, endX);
    }
    for (var i = 0; i < props; i++) {
      _prop(startX, endX);
    }
    for (var i = 0; i + 1 < breathers.length; i += 2) {
      final x0 = math.max(startX, breathers[i]);
      final x1 = math.min(endX, breathers[i + 1]);
      if (x1 - x0 < 80) continue;
      for (var k = 0; k < GameTuning.breatherBonusActors; k++) {
        switch (_rng.nextInt(3)) {
          case 0:
            _badGuy(x0, x1);
          case 1:
            _goodGuy(x0, x1);
          default:
            _prop(x0, x1);
        }
      }
    }
  }

  void _badGuy(double x0, double x1) {
    for (var t = 0; t < _tries; t++) {
      final cx = _rng.range(x0 + 30, x1 - 30);
      final y = b.pathYAt(cx);
      final nearFloor = GameTuning.floorY - y < GameTuning.badGuyPathReach;
      final nearCeiling = y - GameTuning.ceilingY < GameTuning.badGuyPathReach;
      final bool ceiling;
      if (nearFloor || nearCeiling) {
        ceiling = nearCeiling && !(nearFloor && _rng.chance(0.5));
      } else {
        // Not on the path here: still place some, on the nearer surface.
        if (!_rng.chance(0.35)) continue;
        ceiling = y < GameTuning.worldHeight / 2;
      }
      final a = _pool.acquire()
        ..standAt(ActorKind.badGuy, cx, ceiling: ceiling);
      if (_tryAdd(a)) return;
    }
  }

  void _goodGuy(double x0, double x1) {
    const keep = GameTuning.bulletReach + GameTuning.goodGuyPathGap;
    for (var t = 0; t < _tries; t++) {
      final cx = _rng.range(x0 + 30, x1 - 30);
      final a = _pool.acquire()
        ..standAt(ActorKind.goodGuy, cx, ceiling: _rng.chance(0.5));
      if (_pathDistSq(a) < keep * keep) {
        _pool.release(a);
        continue;
      }
      if (_tryAdd(a)) return;
    }
  }

  void _prop(double x0, double x1) {
    for (var t = 0; t < _tries; t++) {
      final kind = _props[_rng.nextInt(_props.length)];
      final cx = _rng.range(x0 + 40, x1 - 40);
      final a = _pool.acquire();
      if (kind == ActorKind.target) {
        final cy = (b.pathYAt(cx) + _rng.range(-30, 30)).clamp(
          GameTuning.ceilingY + 40,
          GameTuning.floorY - 40,
        );
        a.floatAt(kind, cx, cy);
      } else {
        a.standAt(kind, cx, ceiling: _rng.chance(0.3));
      }
      if (_tryAdd(a)) return;
    }
  }

  double _pathDistSq(Actor a) {
    final c = b.chunk;
    var best = double.infinity;
    final first = math.max(0, c.lowerBound(a.x - 200) - 1);
    final last = math.min(c.pathCount - 1, c.lowerBound(a.x + a.w + 200));
    for (var i = first; i < last; i++) {
      final d = a.distSq(
        c.pathX[i],
        c.pathY[i],
        c.pathX[i + 1],
        c.pathY[i + 1],
      );
      if (d < best) best = d;
    }
    return best;
  }

  bool _tryAdd(Actor a) {
    final c = b.chunk;
    var ok = a.x >= c.startX && a.x + a.w <= c.endX;
    if (ok) {
      for (final o in c.obstacles) {
        if (a.x < o.maxX + _gap &&
            a.x + a.w > o.minX - _gap &&
            a.y < o.maxY + _gap &&
            a.y + a.h > o.minY - _gap) {
          ok = false;
          break;
        }
      }
    }
    if (ok) {
      for (final other in c.actors) {
        if (a.x < other.x + other.w + _gap &&
            a.x + a.w > other.x - _gap &&
            a.y < other.y + other.h + _gap &&
            a.y + a.h > other.y - _gap) {
          ok = false;
          break;
        }
      }
    }
    if (!ok) {
      _pool.release(a);
      return false;
    }
    a.phase = _rng.range(0, 2 * math.pi);
    c.actors.add(a);
    return true;
  }
}
