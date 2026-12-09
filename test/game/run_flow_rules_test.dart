import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/game/run/run_controller.dart';
import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

KeyDownEvent _down(LogicalKeyboardKey key, PhysicalKeyboardKey physical) =>
    KeyDownEvent(
      physicalKey: physical,
      logicalKey: key,
      timeStamp: Duration.zero,
    );

void _run(CurveShotGame game, double seconds, {double dt = 1 / 60}) {
  for (var t = 0.0; t < seconds; t += dt) {
    game.update(dt);
  }
}

void main() {
  FlameTester<CurveShotGame>(
      () => CurveShotGame(seed: 3),
      gameSize: Vector2(1280, 720),
      // Stand-ins for the real pause and game-over screens.
      createGameWidget: (game) => GameWidget(
        game: game,
        overlayBuilderMap: {
          CurveShotGame.pauseOverlay: (_, _) => const SizedBox(),
          CurveShotGame.runOverOverlay: (_, _) => const SizedBox(),
        },
      ),
    )
    ..testGameWidget(
      'Esc or P cannot start a run held behind the picker or tutorial',
      verify: (game, tester) async {
        game.hold(on: true);
        for (final (key, physical) in [
          (LogicalKeyboardKey.escape, PhysicalKeyboardKey.escape),
          (LogicalKeyboardKey.keyP, PhysicalKeyboardKey.keyP),
          (LogicalKeyboardKey.space, PhysicalKeyboardKey.space),
        ]) {
          game.onKeyEvent(_down(key, physical), {key});
        }
        game.pause();
        _run(game, 1);
        expect(game.isPaused, isTrue);
        expect(game.pausedMenu.value, isFalse);
        expect(game.run.steps, 0);

        game.hold(on: false);
        _run(game, 0.5);
        expect(game.run.steps, greaterThan(0));
      },
    )
    ..testGameWidget(
      'losing the last shield shows game over after a short beat',
      verify: (game, tester) async {
        _run(game, 0.2);
        game.run.end = RunEnd.shieldsGone;
        _run(game, GameTuning.runOverDelay - 0.2);
        expect(game.runOver.value, isFalse);
        _run(game, 0.3);
        expect(game.runOver.value, isTrue);
      },
    )
    ..testGameWidget(
      'ending the run from the pause menu shows game over at once',
      verify: (game, tester) async {
        _run(game, 0.2);
        game
          ..pause()
          ..endRun();
        expect(game.pausedMenu.value, isFalse);
        game.update(1 / 60);
        expect(game.runOver.value, isTrue);
      },
    )
    ..testGameWidget(
      'a device that cannot keep up drops to Low graphics',
      verify: (game, tester) async {
        expect(game.highQuality, isTrue);
        _run(game, 1, dt: 1 / 25);
        expect(game.highQuality, isTrue, reason: 'one slow patch is fine');
        _run(game, GameTuning.autoLowAfter + 2, dt: 1 / 25);
        expect(game.highQuality, isFalse);
      },
    );
}
