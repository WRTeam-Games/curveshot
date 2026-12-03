/// Turns variable frame times into a whole number of fixed simulation steps.
///
/// Feed each frame's delta into [advance], run that many steps, then render
/// with [alpha] to interpolate between the last two simulated states.
class FixedStepClock {
  /// Creates a clock running at [hz] steps per second.
  new({required double hz, this.maxFrameTime = 0.25, this.maxSteps = 12})
    : step = 1 / hz;

  /// Length of one simulation step in seconds.
  final double step;

  /// Frame times above this are clamped.
  final double maxFrameTime;

  /// Most steps run in a single frame. Extra time is dropped.
  final int maxSteps;

  double _accumulator = 0;

  /// How far the render time sits between the previous and the current
  /// simulated state, from 0 to 1.
  double get alpha => _accumulator / step;

  /// Adds [dt] seconds of frame time and returns how many steps to simulate.
  int advance(double dt) {
    _accumulator += dt.clamp(0, maxFrameTime);
    var steps = 0;
    // A tiny epsilon keeps 1/60 s frames from losing a step to rounding.
    while (_accumulator + 1e-9 >= step && steps < maxSteps) {
      _accumulator -= step;
      steps++;
    }
    if (steps == maxSteps && _accumulator >= step) _accumulator = 0;
    if (_accumulator < 0) _accumulator = 0;
    return steps;
  }

  /// Clears any stored time.
  void reset() => _accumulator = 0;
}

/// Evens out frame times. Browsers report each frame's delta with a few
/// milliseconds of jitter, which makes fast scrolling stutter and look
/// doubled. Deltas close to the running average are replaced by it; real
/// hitches (far from the average) pass through untouched, so no time is
/// lost.
class FrameSmoother {
  /// Creates a smoother.
  new({this.tolerance = 0.3, this.rate = 0.08});

  /// How far (as a fraction of the average) a delta may stray and still be
  /// smoothed.
  final double tolerance;

  /// How quickly the average follows new deltas, 0 to 1.
  final double rate;

  double _average = 0;

  /// Returns the delta to use for a frame that took [dt] seconds.
  double smooth(double dt) {
    if (dt <= 0 || dt > 0.1) return dt;
    if (_average == 0) {
      _average = dt;
      return dt;
    }
    final near = (dt - _average).abs() <= _average * tolerance;
    _average += (dt - _average) * rate;
    return near ? _average : dt;
  }

  /// Forgets the average (after a pause).
  void reset() => _average = 0;
}
