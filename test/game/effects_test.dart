import 'package:curveshot/game/fx/effects.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('popup texts stay in a bounded cache over a long run', () {
    final effects = Effects();
    for (var i = 0; i < 1000; i++) {
      effects.popup(0, 0, '+$i', bad: i.isOdd);
    }
    expect(effects.cachedTexts, lessThanOrEqualTo(64));
    expect(effects.cachedTexts, greaterThan(0));
    // A repeated popup reuses its laid-out text.
    final before = effects.cachedTexts;
    effects.popup(0, 0, '+999', bad: true);
    expect(effects.cachedTexts, before);
  });
}
