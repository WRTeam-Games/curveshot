import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/ui/widgets/hud.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<CurveShotGame> pumpHud(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = CurveShotGame(seed: 1);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Hud(game: game)),
      ),
    );
    return game;
  }

  testWidgets('combo ring shows the multiplier while a combo runs', (
    tester,
  ) async {
    final game = await pumpHud(tester);
    final ring = find.byType(ComboRing);
    expect(ring, findsOneWidget);
    var opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: ring, matching: find.byType(AnimatedOpacity)),
    );
    expect(opacity.opacity, 0);

    game.run.scoring
      ..combo = 3
      ..comboTimer = GameTuning.comboWindow / 2;
    game.hud.value = const HudData(combo: 3, comboFraction: 0.5);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('x3'), findsOneWidget);
    opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: ring, matching: find.byType(AnimatedOpacity)),
    );
    expect(opacity.opacity, 1);

    // Combo ends: the ring hides and its ticker stops so the tree settles.
    game.run.scoring
      ..combo = 1
      ..comboTimer = 0;
    game.hud.value = const HudData();
    await tester.pumpAndSettle();
    opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(of: ring, matching: find.byType(AnimatedOpacity)),
    );
    expect(opacity.opacity, 0);
  });

  test('ring colour warms from gold to orange to hazard red', () {
    expect(comboRingColor(1), Palette.gold);
    expect(comboRingColor(0.5), Palette.gold);
    expect(comboRingColor(0.25), Palette.orange);
    expect(comboRingColor(0), Palette.hazard);
    final mid = comboRingColor(0.12);
    expect(mid, isNot(Palette.orange));
    expect(mid, isNot(Palette.hazard));
  });
}
