import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/ui/overlays/game_over_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  for (final (name, size) in [
    ('a landscape phone', const Size(844, 390)),
    ('a small landscape phone', const Size(667, 340)),
    ('a desktop', const Size(1280, 800)),
  ]) {
    testWidgets('on $name every key, OK included, is on screen', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides(),
          child: MaterialApp(
            home: Scaffold(
              body: GameOverOverlay(
                game: CurveShotGame(seed: 3),
                onPlayAgain: () {},
                onTitle: () {},
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      for (final key in ['OK', 'SPACE', 'Q', 'P', 'M']) {
        final box = tester.getRect(find.text(key));
        expect(
          (Offset.zero & size).contains(box.bottomRight),
          isTrue,
          reason: '$key at $box',
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
