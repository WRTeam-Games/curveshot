import 'dart:math' as math;
import 'dart:typed_data';

import 'package:curveshot/core/rng.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/run/difficulty.dart';

/// Simulates one continuous, human-plausible bullet trajectory with the real
/// physics code. Obstacles are placed around it, so a player can always get
/// through.
///
/// The path starts exactly where the player starts and uses the same speed
/// curve, so replaying the recorded flip steps from the start of a run
/// follows it exactly.
///
/// Alongside the safe path it flies two "mistimed" copies of the bullet for
/// each flip, kept until the next flip: one that tapped
/// `GameTuning.targetTimingSlack` of the gap early and one that tapped that
/// much late. For every sample it records the lowest and highest y of the
/// path and those copies, so targets can go where a slightly off tap still
/// flies through them.
class SafePathSimulator {
  /// Creates a simulator whose flip timing comes from the given RNG.
  new(this._rng) {
    _schedule();
  }

  final SeededRng _rng;
  final BulletBody _body = BulletBody();
  static const double _dt = 1 / GameTuning.simHz;

  /// Mistimed copies: [0] early and [1] late for the coming or latest
  /// flip; [2] and [3] the pair for the flip before, kept only until the
  /// coming flip happens on time.
  final List<_Ghost> _ghosts = List.generate(4, (_) => _Ghost());

  /// Step at which the next safe-path flip happens.
  int _flipAt = 0;

  /// How many steps early or late the mistimed copies tap for that flip.
  int _shift = 0;
  int _step = 0;

  /// Rolling buffer of samples not yet handed out past their chunk.
  final Float64List _xs = Float64List(4096);
  final Float64List _ys = Float64List(4096);
  final Int32List _steps = Int32List(4096);
  final Float64List _lo = Float64List(4096);
  final Float64List _hi = Float64List(4096);
  int _count = 0;

  /// Flip steps (global) with the x where they happened.
  final List<int> _flipSteps = [];
  final List<double> _flipXs = [];

  double _interval() => _rng.chance(GameTuning.quickFlipChance)
      ? _rng.range(GameTuning.minFlipInterval, GameTuning.quickFlipMax)
      : _rng.range(GameTuning.quickFlipMax, GameTuning.maxFlipInterval);

  void _schedule() {
    final gap = math.max(1, (_interval() * GameTuning.simHz).round());
    _flipAt = _step + gap;
    _shift = (gap * GameTuning.targetTimingSlack).round();
  }

  /// x of the newest simulated sample.
  double get headX => _body.x;

  /// Simulates until the path reaches [x].
  void simulateTo(double x) {
    while (_body.x < x) {
      // The previous pair follows the coming flip for one last step, then
      // is dropped.
      var dropOld = false;
      if (_shift > 0 && _step == _flipAt - _shift) {
        // Keep the last pair until the coming flip and start a fresh pair:
        // the early copy taps now.
        final g = _ghosts;
        final early = g[2];
        final late = g[3];
        g[2] = g[0];
        g[3] = g[1];
        g[0] = early
          ..copy(_body)
          ..skipMainFlip = true
          ..body.flip();
        g[1] = late..active = false;
      }
      if (_step == _flipAt) {
        _flipSteps.add(_step);
        _flipXs.add(_body.x);
        dropOld = true;
        if (_shift > 0) {
          _ghosts[1]
            ..copy(_body)
            ..skipMainFlip = true
            ..flipAt = _step + _shift;
        }
        for (final g in _ghosts) {
          if (!g.active) continue;
          if (g.skipMainFlip) {
            g.skipMainFlip = false;
          } else {
            g.body.flip();
          }
        }
        _body.flip();
        _schedule();
      }
      final meters =
          (_body.x - GameTuning.bulletStartX) / GameTuning.unitsPerMeter;
      final speed = speedAt(meters);
      _body.step(_dt, speed);
      var lo = _body.y;
      var hi = _body.y;
      for (final g in _ghosts) {
        if (!g.active) continue;
        if (g.flipAt == _step) g.body.flip();
        g.body.step(_dt, speed);
        lo = math.min(lo, g.body.y);
        hi = math.max(hi, g.body.y);
      }
      _step++;
      _xs[_count] = _body.x;
      _ys[_count] = _body.y;
      _steps[_count] = _step;
      _lo[_count] = lo;
      _hi[_count] = hi;
      _count++;
      if (dropOld) {
        _ghosts[2].active = false;
        _ghosts[3].active = false;
      }
    }
  }

  /// Copies the samples with x in `[x0, x1]` into the given buffers and
  /// returns how many were copied.
  ///
  /// [outLo] and [outHi] get the lowest and highest y of the path and its
  /// mistimed copies at each sample.
  int copyRange(
    double x0,
    double x1,
    Float64List outX,
    Float64List outY, {
    Float64List? outLo,
    Float64List? outHi,
  }) {
    var n = 0;
    for (var i = 0; i < _count && n < outX.length; i++) {
      final x = _xs[i];
      if (x < x0) continue;
      if (x > x1) break;
      outX[n] = x;
      outY[n] = _ys[i];
      outLo?[n] = _lo[i];
      outHi?[n] = _hi[i];
      n++;
    }
    return n;
  }

  /// Adds the flip steps that happened at x in `[x0, x1)` to [out].
  void flipsIn(double x0, double x1, List<int> out) {
    for (var i = 0; i < _flipXs.length; i++) {
      final x = _flipXs[i];
      if (x >= x0 && x < x1) out.add(_flipSteps[i]);
    }
  }

  /// Forgets everything left of [x] to keep the buffer small.
  void dropBefore(double x) {
    var keepFrom = 0;
    while (keepFrom < _count && _xs[keepFrom] < x) {
      keepFrom++;
    }
    if (keepFrom == 0) return;
    final remaining = _count - keepFrom;
    _xs.setRange(0, remaining, _xs, keepFrom);
    _ys.setRange(0, remaining, _ys, keepFrom);
    _steps.setRange(0, remaining, _steps, keepFrom);
    _lo.setRange(0, remaining, _lo, keepFrom);
    _hi.setRange(0, remaining, _hi, keepFrom);
    _count = remaining;
    var f = 0;
    while (f < _flipXs.length && _flipXs[f] < x) {
      f++;
    }
    _flipXs.removeRange(0, f);
    _flipSteps.removeRange(0, f);
  }
}

/// A copy of the bullet that taps one flip early or late, then follows the
/// safe path's later flips on time.
class _Ghost {
  final BulletBody body = BulletBody();

  /// Being simulated.
  bool active = false;

  /// Ignore the safe path's next flip (this copy taps it on its own).
  bool skipMainFlip = false;

  /// Step at which this copy taps late, or -1.
  int flipAt = -1;

  void copy(BulletBody from) {
    body
      ..x = from.x
      ..y = from.y
      ..vx = from.vx
      ..vy = from.vy
      ..gravityDir = from.gravityDir
      ..angle = from.angle
      ..contact = from.contact;
    active = true;
    flipAt = -1;
  }
}
