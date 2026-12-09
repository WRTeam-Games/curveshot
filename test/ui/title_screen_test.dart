import 'package:curveshot/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('title shows the name, Play and the top runs', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final board = MemoryLeaderboard()..entries.add(entry('ACE', 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(board: board),
        child: const CurveShotApp(splash: false),
      ),
    );
    // The attract-mode game never settles, so pump a few frames instead.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('CurveShot'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('ALL-TIME TOP 5'), findsOneWidget);
    expect(find.text('ACE'), findsOneWidget);
  });
}
