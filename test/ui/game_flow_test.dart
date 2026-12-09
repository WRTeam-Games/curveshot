import 'package:curveshot/app/app.dart';
import 'package:curveshot/app/palette.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/ui/widgets/hud.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

Future<void> _frames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

CurveShotGame _game(WidgetTester tester) => tester
    .widget<GameWidget<CurveShotGame>>(find.byType(GameWidget<CurveShotGame>))
    .game!;

void main() {
  testWidgets('end of run: HUD hides, name saves, board shows', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final board = MemoryLeaderboard();
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(board: board),
        child: const CurveShotApp(splash: false),
      ),
    );
    await _frames(tester, 5);
    await tester.tap(find.text('PLAY'));
    await _frames(tester);
    // Every run starts with the bullet colour picker; pick pink.
    expect(find.text('PICK YOUR BULLET'), findsOneWidget);
    await tester.tap(find.text('PINK'));
    await _frames(tester);
    expect(find.text('PICK YOUR BULLET'), findsNothing);
    final first = _game(tester);
    expect(first.bulletColor, Palette.magenta);
    expect(find.byType(Hud), findsOneWidget);

    first.endRun();
    await _frames(tester);
    // The HUD goes away the moment the run ends.
    expect(find.byType(Hud), findsNothing);
    expect(find.text('ENTER YOUR NAME'), findsOneWidget);

    // Saving a typed name also updates settings, which rebuilds the
    // screen. The game and the board must stay visible.
    // A physical keyboard types straight away, before any tap.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pump();
    await tester.tap(find.text('A').last);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _frames(tester);
    expect(board.entries.single.name, 'BA');
    // The run remembers the bullet colour it was played with (Pink).
    expect(board.entries.single.bulletColor, 1);
    expect(find.text('PLAY AGAIN'), findsOneWidget);
    expect(find.byType(FutureBuilder<void>), findsOneWidget);

    await tester.tap(find.text('PLAY AGAIN'));
    await _frames(tester);
    // The picker comes back and starts on the last colour; with no input
    // it launches on its own.
    expect(find.text('PICK YOUR BULLET'), findsOneWidget);
    await _frames(tester, 110);
    expect(find.text('PICK YOUR BULLET'), findsNothing);
    expect(_game(tester).bulletColor, Palette.magenta);
    expect(identical(_game(tester), first), isFalse);
    expect(find.byType(Hud), findsOneWidget);
    expect(find.text('PLAY AGAIN'), findsNothing);

    // The next player starts with an empty name, not the last one.
    _game(tester).endRun();
    await _frames(tester);
    expect(find.text('ENTER YOUR NAME'), findsOneWidget);
    expect(find.text('_'), findsOneWidget);
    expect(find.text('BA_'), findsNothing);
  });
}
