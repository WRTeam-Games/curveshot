import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/ui/overlays/game_over_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  Future<MemoryLeaderboard> pumpOverlay(
    WidgetTester tester, {
    Duration idle = const Duration(seconds: 30),
    VoidCallback? onTitle,
  }) async {
    tester.view.physicalSize = const Size(1600, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final board = MemoryLeaderboard()..entries.add(entry('TOP', 99999));
    final game = CurveShotGame(seed: 1);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(board: board),
        child: MaterialApp(
          home: Scaffold(
            body: GameOverOverlay(
              game: game,
              onPlayAgain: () {},
              onTitle: onTitle ?? () {},
              idleTimeout: idle,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return board;
  }

  Future<void> tapKeys(WidgetTester tester, String text) async {
    for (final ch in text.split('')) {
      await tester.tap(find.text(ch).last);
      await tester.pump();
    }
  }

  testWidgets('rejects a rude name and an empty one', (tester) async {
    final board = await pumpOverlay(tester);
    await tester.tap(find.text('OK'));
    await tester.pump();
    expect(find.text('Type a name'), findsOneWidget);
    await tapKeys(tester, 'SH1T');
    await tester.tap(find.text('OK'));
    await tester.pump();
    expect(find.text('Please pick another name'), findsOneWidget);
    expect(board.entries.length, 1);
  });

  testWidgets('saves a new entry and highlights it', (tester) async {
    final board = await pumpOverlay(tester);
    await tapKeys(tester, 'NEO');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(board.entries.length, 2);
    expect(board.entries.last.name, 'NEO');
    expect(find.text('NEO: 0'), findsOneWidget);
    expect(find.textContaining('ALL-TIME #2'), findsOneWidget);
    expect(find.text('PLAY AGAIN'), findsOneWidget);
  });

  testWidgets('limits names to 12 characters', (tester) async {
    final board = await pumpOverlay(tester);
    await tapKeys(tester, 'ABCDEFGHIJKLMN');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(board.entries.last.name, 'ABCDEFGHIJKL');
  });

  testWidgets('saves as Guest and returns to title when idle', (tester) async {
    var toTitle = false;
    final board = await pumpOverlay(
      tester,
      idle: const Duration(seconds: 2),
      onTitle: () => toTitle = true,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(board.entries.any((e) => e.name == 'Guest'), isTrue);
    expect(toTitle, isTrue);
  });
}
