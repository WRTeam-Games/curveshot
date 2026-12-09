import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _button({bool pulse = true, bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(
      body: Center(
        child: NeonButton(label: 'Play', pulse: pulse, onPressed: () {}),
      ),
    ),
  ),
);

/// The button's outer scale, where the idle breath shows.
double _scale(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(NeonButton),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getMaxScaleOnAxis();

Future<List<double>> _sample(WidgetTester tester) async {
  final seen = <double>[];
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
    seen.add(_scale(tester));
  }
  return seen;
}

void main() {
  testWidgets('a pulsing button breathes, gently', (tester) async {
    await tester.pumpWidget(_button());
    final seen = await _sample(tester);
    expect(seen.toSet().length, greaterThan(3));
    expect(seen.every((s) => s >= 1 && s <= 1.03), isTrue);
  });

  testWidgets('a plain button, or reduce motion, stays still', (tester) async {
    await tester.pumpWidget(_button(pulse: false));
    expect((await _sample(tester)).toSet(), {1.0});
    await tester.pumpWidget(_button(reduceMotion: true));
    expect((await _sample(tester)).toSet(), {1.0});
  });
}
