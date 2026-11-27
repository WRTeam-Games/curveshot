import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('speed starts at start speed, rises and caps', () {
    expect(speedAt(0), GameTuning.startSpeed);
    var last = 0.0;
    for (var m = 0.0; m < 10000; m += 25) {
      final s = speedAt(m);
      expect(s, greaterThanOrEqualTo(last));
      expect(s, lessThanOrEqualTo(GameTuning.maxSpeed + 1e-9));
      last = s;
    }
    expect(
      speedAt(GameTuning.speedRampMeters),
      closeTo(GameTuning.maxSpeed, 1e-6),
    );
    expect(speedAt(1000000), closeTo(GameTuning.maxSpeed, 1e-6));
  });

  test('clearance shrinks but never below the floor', () {
    expect(difficultyAt(0).clearance, GameTuning.startClearance);
    for (var m = 0.0; m < 20000; m += 50) {
      expect(
        difficultyAt(m).clearance,
        greaterThanOrEqualTo(GameTuning.minClearance),
      );
    }
    expect(difficultyAt(1000000).clearance, GameTuning.minClearance);
  });

  test('density keeps rising after the speed cap', () {
    final atCap = difficultyAt(GameTuning.speedRampMeters).density;
    expect(
      difficultyAt(GameTuning.speedRampMeters * 2).density,
      greaterThan(atCap),
    );
    expect(difficultyAt(1000000).density, lessThanOrEqualTo(1));
  });

  test('patterns unlock by distance', () {
    expect(difficultyAt(0).allows(GameTuning.pillarsFrom), isFalse);
    expect(
      difficultyAt(GameTuning.pillarsFrom).allows(GameTuning.pillarsFrom),
      isTrue,
    );
  });
}
