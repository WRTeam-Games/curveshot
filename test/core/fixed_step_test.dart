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
}
