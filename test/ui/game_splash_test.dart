import 'package:curveshot/ui/widgets/game_splash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

Widget _app({bool reduceMotion = false}) => ProviderScope(
  overrides: testOverrides(),
  child: MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: GameSplash(child: child!),
    ),
    home: const Scaffold(body: Text('HOME')),
  ),
);

Future<void> _play(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  testWidgets('plays over the app, then fades to it', (tester) async {
    await tester.pumpWidget(_app());
    await _play(tester, 2300);
    // The app is built underneath but held offstage while the card plays.
    expect(find.text('HOME'), findsNothing);
    expect(find.text('HOME', skipOffstage: false), findsOneWidget);
    expect(find.text('TAP TO FLIP GRAVITY'), findsOneWidget);

    await _play(tester, 1300);
    expect(find.text('HOME').hitTestable(), findsOneWidget);
    expect(find.text('TAP TO FLIP GRAVITY'), findsNothing);
  });

  testWidgets('a tap skips straight to the fade', (tester) async {
    await tester.pumpWidget(_app());
    await _play(tester, 300);
    await tester.tapAt(const Offset(10, 10));
    await _play(tester, 700);
    // Gone, not just faded: the app takes taps again.
    expect(find.text('HOME').hitTestable(), findsOneWidget);
  });

  testWidgets('with reduce motion it shows the finished card and fades', (
    tester,
  ) async {
    await tester.pumpWidget(_app(reduceMotion: true));
    await tester.pump();
    expect(find.text('TAP TO FLIP GRAVITY'), findsOneWidget);
    expect(find.text('HOME').hitTestable(), findsNothing);
    await _play(tester, 800);
    expect(find.text('HOME').hitTestable(), findsOneWidget);
  });
}
