import 'dart:async';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/overlays/game_over_overlay.dart';
import 'package:curveshot/ui/overlays/pause_overlay.dart';
import 'package:curveshot/ui/overlays/tutorial_overlay.dart';
import 'package:curveshot/ui/screens/settings_screen.dart';
import 'package:curveshot/ui/widgets/debug_overlay.dart';
import 'package:curveshot/ui/widgets/hud.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hosts a run: the game, the HUD, pause, the tutorial on the first run,
/// and the game-over flow. Pauses itself when the app loses focus.
class GameScreen extends ConsumerStatefulWidget {
  /// Creates the game screen.
  const new({super.key});

  /// Route name.
  static const String routeName = '/play';

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late CurveShotGame _game = _newGame();
  int _runId = 0;
  bool _tutorial = false;
  late final AppLifecycleListener _lifecycle;

  GameSettings get _settings => ref.read(settingsProvider.notifier).current;

  CurveShotGame _newGame() =>
      CurveShotGame(audio: ref.read(audioServiceProvider), settings: _settings);

  @override
  void initState() {
    super.initState();
    _tutorial = !_settings.tutorialSeen;
    if (_tutorial) _game.hold(on: true);
    _lifecycle = AppLifecycleListener(
      onInactive: _autoPause,
      onHide: _autoPause,
      onPause: _autoPause,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _autoPause() {
    if (!_tutorial) _game.pause();
  }

  void _finishTutorial() {
    setState(() => _tutorial = false);
    _game.hold(on: false);
    unawaited(
      ref
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(tutorialSeen: true)),
    );
  }

  void _playAgain() => setState(() {
    _runId++;
    _game = _newGame();
  });

  void _toTitle() => Navigator.of(context).popUntil((r) => r.isFirst);

  Future<void> _openSettings() async {
    await Navigator.of(context).pushNamed(SettingsScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider, (_, next) {
      final s = next.value;
      if (s != null) _game.settings = s;
    });
    final showFps = ref.watch(settingsProvider).value?.showFps ?? false;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _game.isPaused ? _toTitle() : _game.pause();
      },
      child: Scaffold(
        backgroundColor: Palette.night,
        body: Stack(
          // Always fill the screen, whatever the HUD is doing.
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: GameWidget<CurveShotGame>(
                key: ValueKey(_runId),
                game: _game,
                overlayBuilderMap: {
                  CurveShotGame.pauseOverlay: (context, game) => PauseOverlay(
                    onResume: game.resume,
                    onEndRun: game.endRun,
                    onSettings: _openSettings,
                    onQuit: _toTitle,
                  ),
                  CurveShotGame.runOverOverlay: (context, game) =>
                      GameOverOverlay(
                        game: game,
                        onPlayAgain: _playAgain,
                        onTitle: _toTitle,
                      ),
                },
              ),
            ),
            // The HUD hides the moment the run ends.
            ValueListenableBuilder<bool>(
              valueListenable: _game.runOver,
              builder: (context, over, _) => Offstage(
                offstage: over,
                child: Hud(key: ValueKey('hud$_runId'), game: _game),
              ),
            ),
            if (showFps) DebugOverlay(game: _game),
            if (_tutorial)
              Positioned.fill(child: TutorialOverlay(onDone: _finishTutorial)),
          ],
        ),
      ),
    );
  }
}
