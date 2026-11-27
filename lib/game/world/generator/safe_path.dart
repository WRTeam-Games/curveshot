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
class SafePathSimulator {
  /// Creates a simulator whose flip timing comes from the given RNG.
  new(this._rng) {
    _nextFlipIn = _interval();
  }

  final SeededRng _rng;
  final BulletBody _body = BulletBody();
  static const double _dt = 1 / GameTuning.simHz;

  double _nextFlipIn = 0;
  int _step = 0;

  /// Rolling buffer of samples not yet handed out past their chunk.
  final Float64List _xs = Float64List(4096);
  final Float64List _ys = Float64List(4096);
  final Int32List _steps = Int32List(4096);
  int _count = 0;

  /// Flip steps (global) with the x where they happened.
  final List<int> _flipSteps = [];
  final List<double> _flipXs = [];

  double _interval() => _rng.chance(GameTuning.quickFlipChance)
      ? _rng.range(GameTuning.minFlipInterval, GameTuning.quickFlipMax)
      : _rng.range(GameTuning.quickFlipMax, GameTuning.maxFlipInterval);

  /// x of the newest simulated sample.
  double get headX => _body.x;

  /// Simulates until the path reaches [x].
  void simulateTo(double x) {
    while (_body.x < x) {
      _nextFlipIn -= _dt;
      if (_nextFlipIn <= 0) {
        _flipSteps.add(_step);
        _flipXs.add(_body.x);
        _body.flip();
        _nextFlipIn = _interval();
      }
      final meters =
          (_body.x - GameTuning.bulletStartX) / GameTuning.unitsPerMeter;
      _body.step(_dt, speedAt(meters));
      _step++;
      _xs[_count] = _body.x;
      _ys[_count] = _body.y;
      _steps[_count] = _step;
      _count++;
    }
  }

  /// Copies the samples with x in `[x0, x1]` into the given buffers and
  /// returns how many were copied.
  int copyRange(double x0, double x1, Float64List outX, Float64List outY) {
    var n = 0;
    for (var i = 0; i < _count && n < outX.length; i++) {
      final x = _xs[i];
      if (x < x0) continue;
      if (x > x1) break;
      outX[n] = x;
      outY[n] = _ys[i];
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
    _count = remaining;
    var f = 0;
    while (f < _flipXs.length && _flipXs[f] < x) {
      f++;
    }
    _flipXs.removeRange(0, f);
    _flipSteps.removeRange(0, f);
  }
}
