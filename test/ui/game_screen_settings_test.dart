import 'package:curveshot/app/palette.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/ui/overlays/bullet_pick_overlay.dart';
import 'package:curveshot/ui/overlays/tutorial_overlay.dart';
import 'package:curveshot/ui/screens/game_screen.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _DelayedSettings extends MemorySettings {
  new(super.value, this.delay);

  final Duration delay;

  @override
  Future<GameSettings> load() async {
    await Future<void>.delayed(delay);
    return value;
  }
}

void main() {
  testWidgets('waits for loaded settings before showing tutorial or picker', (
    tester,
  ) async {
    final settings = _DelayedSettings(
      const GameSettings(tutorialSeen: true, bulletColor: 3),
      const Duration(milliseconds: 100),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(settings: settings),
        child: const MaterialApp(home: GameScreen()),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(TutorialOverlay), findsNothing);
    expect(find.byType(BulletPickOverlay), findsNothing);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(TutorialOverlay), findsNothing);
    final picker = tester.widget<BulletPickOverlay>(
      find.byType(BulletPickOverlay),
    );
    expect(picker.initial, 3);
    expect(Palette.bulletColorNames[picker.initial], 'Gold');
    final game = tester
        .widget<GameWidget<CurveShotGame>>(
          find.byType(GameWidget<CurveShotGame>),
        )
        .game!;
    expect(game.bulletColor, Palette.gold);
    expect(game.isPaused, isTrue);
  });
}
