import 'dart:math' as math;

import 'package:curveshot/core/math/easing.dart';
import 'package:curveshot/core/pool.dart';
import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/generator/chunk_builder.dart';

/// Places stickmen and props in a chunk after its obstacles, in readable
/// formations built around the safe path:
///
/// - **Squads**: 2 to 4 bad guys in a line where the safe path slides along
///   a surface. Following the path mows them down for a combo.
/// - **Target trails**: targets spaced along the safe path through open
///   air, tracing the curve the player should fly.
/// - **Shield orbs**: now and then, one orb on the safe path in open air,
///   never in the opening stretch of a run.
/// - **Hostages**: good guys standing next to a squad or under a trail, but
///   never on the safe path, so skill keeps you clean.
/// - **Props**: at the ends of slides and in breathers, as combo extenders.
///
/// Actors never overlap obstacles or each other.
class ActorPlacer {
  /// Creates a placer for [b]'s chunk.
  new(this.b, this._pool, this._rng);

  /// The chunk being filled.
  final ChunkBuilder b;
  final Pool<Actor> _pool;
  final SeededRng _rng;

  static const double _gap = 14;
  static const double _squadSpacing = 74;
  static const double _trailSpacing = 130;
  static const double _sampleStep = 24;
  static const List<ActorKind> _groundProps = [
    ActorKind.crate,
    ActorKind.barrel,
    ActorKind.glass,
    ActorKind.bottles,
  ];

  double get _goodKeep => GameTuning.bulletReach + GameTuning.goodGuyPathGap;

  /// Fills `[startX, chunk.endX)`. [breathers] holds pairs of x ranges that
  /// get extra actors.
  void place(double startX, List<double> breathers) {
    final d = b.params.density;
    final endX = b.chunk.endX;
    final squads = lerpDouble(
      GameTuning.badGuysStart,
      GameTuning.badGuysMax,
      d,
    ).round();
    final hostages = lerpDouble(
      GameTuning.goodGuysStart,
      GameTuning.goodGuysMax,
      d,
    ).round();
    final props = lerpDouble(
      GameTuning.propsStart,
      GameTuning.propsMax,
      d,
    ).round();

    // Breathers are reward stretches: a squad and a trail each.
    for (var i = 0; i + 1 < breathers.length; i += 2) {
      final x0 = math.max(startX, breathers[i]);
      final x1 = math.min(endX, breathers[i + 1]);
      if (x1 - x0 < 160) continue;
      _squad(x0, x1, size: 3 + _rng.nextInt(2));
      _trail(x0, x1, count: 3 + _rng.nextInt(2));
      _hostage(x0, x1);
      _groundProp(x0, x1);
    }

    for (var i = 0; i < squads; i++) {
      _squad(startX, endX, size: 2 + _rng.nextInt(2));
    }
    // Targets only fit where a slightly off tap still hits them, so every
    // chunk tries for a trail and busier chunks try for a second one.
    _trail(startX, endX, count: 3);
    if (_rng.chance(0.45 + d * 0.4)) _trail(startX, endX, count: 3);
    if (_rng.chance(GameTuning.shieldOrbChance)) _shieldOrb(startX, endX);
    for (var i = 0; i < hostages; i++) {
      _hostage(startX, endX);
    }
    for (var i = 0; i < props; i++) {
      _groundProp(startX, endX);
    }
  }

  /// True when the safe path rides within reach of the floor (1), the
  /// ceiling (-1) or neither (0) at [x].
  int _surfaceAt(double x) {
    final y = b.pathYAt(x);
    if (GameTuning.floorY - y < GameTuning.badGuyPathReach) return 1;
    if (y - GameTuning.ceilingY < GameTuning.badGuyPathReach) return -1;
    return 0;
  }

  /// A line of bad guys along a stretch where the path hugs a surface.
  void _squad(double x0, double x1, {required int size}) {
    final span = (size - 1) * _squadSpacing;
    // Look for a start where the path stays near one surface for the whole
    // squad, starting from a random offset so squads vary.
    final offset = _rng.range(0, 1);
    final start = x0 + 30;
    final end = x1 - 30 - span;
    if (end <= start) return;
    for (var k = 0; k < 24; k++) {
      final sx = start + ((offset + k / 24) % 1) * (end - start);
      final side = _surfaceAt(sx);
      if (side == 0) continue;
      var ok = true;
      for (var x = sx; x <= sx + span; x += _sampleStep) {
        if (_surfaceAt(x) != side) {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      final placed = <Actor>[];
      for (var i = 0; i < size; i++) {
        final a = _pool.acquire()
          ..standAt(
            ActorKind.badGuy,
            sx + i * _squadSpacing,
            ceiling: side < 0,
          );
        if (_tryAdd(a)) placed.add(a);
      }
      if (placed.length >= 2) {
        // A prop right after the squad keeps the combo going.
        if (_rng.chance(0.6)) {
          final a = _pool.acquire()
            ..standAt(
              _groundProps[_rng.nextInt(_groundProps.length)],
              sx + span + _squadSpacing,
              ceiling: side < 0,
            );
          _tryAdd(a);
        }
        return;
      }
      _undo(placed);
    }
  }

  /// Centre y for a floating [kind] at path sample [i] where the path and
  /// its slightly mistimed copies (see `SafePathSimulator`) all fly through
  /// its hit circle, or NaN if there is no such spot in open air.
  double _slackY(int i, ActorKind kind) {
    final c = b.chunk;
    final lo = c.pathLo[i];
    final hi = c.pathHi[i];
    final limit =
        kind.width / 2 + GameTuning.bulletRadius - GameTuning.targetSlackMargin;
    if ((hi - lo) / 2 > limit) return double.nan;
    final y = (lo + hi) / 2;
    final half = kind.height / 2 + _gap;
    if (y - half < GameTuning.ceilingY || y + half > GameTuning.floorY) {
      return double.nan;
    }
    return y;
  }

  /// Up to [count] targets along the safe path through open air, each where
  /// a tap [GameTuning.targetTimingSlack] early or late still hits it.
  void _trail(double x0, double x1, {required int count}) {
    final c = b.chunk;
    final start = x0 + 40;
    final end = x1 - 40;
    if (end - start < _trailSpacing) return;
    for (var k = 0; k < 6; k++) {
      final from = _rng.range(start, math.max(start, end - _trailSpacing * 2));
      final placed = <Actor>[];
      var lastX = double.negativeInfinity;
      for (var i = c.lowerBound(from); i < c.pathCount; i++) {
        final x = c.pathX[i];
        if (x > end || placed.length >= count) break;
        if (x - lastX < _trailSpacing) continue;
        final y = _slackY(i, ActorKind.target);
        if (y.isNaN) continue;
        final a = _pool.acquire()..floatAt(ActorKind.target, x, y);
        if (_tryAdd(a)) {
          placed.add(a);
          lastX = x;
        }
      }
      if (placed.length >= 2) return;
      _undo(placed);
    }
  }

  /// One shield orb on the safe path through open air, at least
  /// [GameTuning.shieldOrbFrom] meters into the run, where a slightly
  /// mistimed tap still catches it.
  void _shieldOrb(double x0, double x1) {
    const from =
        GameTuning.bulletStartX +
        GameTuning.shieldOrbFrom * GameTuning.unitsPerMeter;
    final start = math.max(x0, from) + 40;
    final end = x1 - 40;
    if (end <= start) return;
    final c = b.chunk;
    for (var k = 0; k < 6; k++) {
      for (var i = c.lowerBound(_rng.range(start, end)); i < c.pathCount; i++) {
        final x = c.pathX[i];
        if (x > end) break;
        final y = _slackY(i, ActorKind.shield);
        if (y.isNaN) continue;
        final a = _pool.acquire()..floatAt(ActorKind.shield, x, y);
        if (_tryAdd(a)) return;
      }
    }
  }

  /// A good guy near the action but off the safe path.
  void _hostage(double x0, double x1) {
    for (var t = 0; t < 12; t++) {
      final cx = _rng.range(x0 + 30, x1 - 30);
      // Prefer the surface the path is near, where he's a real temptation.
      final side = _surfaceAt(cx);
      final ceiling = side == 0 ? _rng.chance(0.5) : side < 0;
      final a = _pool.acquire()
        ..standAt(ActorKind.goodGuy, cx, ceiling: ceiling);
      if (_pathDistSq(a) < _goodKeep * _goodKeep) {
        _pool.release(a);
        continue;
      }
      if (_tryAdd(a)) return;
    }
  }

  void _groundProp(double x0, double x1) {
    for (var t = 0; t < 10; t++) {
      final cx = _rng.range(x0 + 40, x1 - 40);
      final side = _surfaceAt(cx);
      final a = _pool.acquire()
        ..standAt(
          _groundProps[_rng.nextInt(_groundProps.length)],
          cx,
          ceiling: side == 0 ? _rng.chance(0.3) : side < 0,
        );
      if (_tryAdd(a)) return;
    }
  }

  void _undo(List<Actor> placed) {
    for (final a in placed) {
      b.chunk.actors.remove(a);
      _pool.release(a);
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
