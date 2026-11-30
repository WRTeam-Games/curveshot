import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/difficulty.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('speed launches fast, eases off, then climbs to the cap', () {
    final launch = speedAt(0);
    expect(
      launch,
      closeTo(GameTuning.startSpeed * (1 + GameTuning.launchBoost), 1e-6),
    );
    // Find the slowest point after the launch.
    var slowest = launch;
    var slowestAt = 0;
    for (var m = 0; m <= 300; m++) {
      final s = speedAt(m.toDouble());
      if (s < slowest) {
        slowest = s;
        slowestAt = m;
      }
    }
    expect(slowest, lessThan(launch * 0.65));
    expect(slowestAt, inInclusiveRange(20, 120));
    // From there it only rises, and caps.
    var last = slowest;
    for (var m = slowestAt + 0.0; m < 10000; m += 25) {
      final s = speedAt(m);
      expect(s, greaterThanOrEqualTo(last - 1e-9));
      last = s;
    }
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
