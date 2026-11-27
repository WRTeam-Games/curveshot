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
