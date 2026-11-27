import 'package:curveshot/core/rng.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SeededRng', () {
    test('same seed gives the same sequence', () {
      final a = SeededRng(42);
      final b = SeededRng(42);
      for (var i = 0; i < 1000; i++) {
        expect(a.nextUint32(), b.nextUint32());
      }
    });

    test('different seeds diverge', () {
      final a = SeededRng(1);
      final b = SeededRng(2);
      final same = List.generate(50, (_) => a.nextUint32() == b.nextUint32());
      expect(same.where((s) => s).length, lessThan(3));
    });

    test('seed 0 works and nextDouble stays in [0, 1)', () {
      final rng = SeededRng(0);
      for (var i = 0; i < 10000; i++) {
        final v = rng.nextDouble();
        expect(v, greaterThanOrEqualTo(0));
        expect(v, lessThan(1));
      }
    });

    test('nextInt stays in range', () {
      final rng = SeededRng(7);
      for (var i = 0; i < 1000; i++) {
        expect(rng.nextInt(5), inInclusiveRange(0, 4));
      }
    });
  });
}
