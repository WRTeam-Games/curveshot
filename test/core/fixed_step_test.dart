import 'package:curveshot/core/fixed_step.dart';
import 'package:flutter_test/flutter_test.dart';

int _stepsFor(double fps, double seconds) {
  final clock = FixedStepClock(hz: 120);
  final frames = (fps * seconds).round();
  var steps = 0;
  for (var i = 0; i < frames; i++) {
    steps += clock.advance(1 / fps);
  }
  return steps;
}

void main() {
  test('same wall time gives the same step count at any frame rate', () {
    for (final fps in [60.0, 90.0, 120.0, 144.0]) {
      expect(_stepsFor(fps, 10), inInclusiveRange(1199, 1200), reason: '$fps');
    }
  });

  test('alpha stays between 0 and 1', () {
    final clock = FixedStepClock(hz: 120);
    for (var i = 0; i < 500; i++) {
      clock.advance(1 / 144);
      expect(clock.alpha, inInclusiveRange(0, 1));
    }
  });

  test('long frames are clamped', () {
    final clock = FixedStepClock(hz: 120, maxSteps: 100);
    expect(clock.advance(5), 30);
  });

  test('frame smoother evens out jitter but keeps real hitches', () {
    final f = FrameSmoother();
    final jittery = [0.016, 0.018, 0.015, 0.017, 0.016, 0.0175, 0.0155];
    var total = 0.0;
    var smoothed = 0.0;
    final out = <double>[];
    for (var i = 0; i < 200; i++) {
      final dt = jittery[i % jittery.length];
      total += dt;
      final s = f.smooth(dt);
      smoothed += s;
      out.add(s);
    }
    // Late frames are nearly equal, and almost no time is lost or gained.
    final tail = out.sublist(150);
    final spread =
        tail.reduce((a, b) => a > b ? a : b) -
        tail.reduce((a, b) => a < b ? a : b);
    expect(spread, lessThan(0.0008));
    expect((smoothed - total).abs() / total, lessThan(0.01));
    // A real hitch passes straight through.
    expect(f.smooth(0.05), 0.05);
  });
}
