import 'dart:async';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/overlays/bullet_pick_overlay.dart';
import 'package:curveshot/ui/overlays/game_over_overlay.dart';
import 'package:curveshot/ui/overlays/pause_overlay.dart';
import 'package:curveshot/ui/overlays/tutorial_overlay.dart';
import 'package:curveshot/ui/screens/settings_screen.dart';
import 'package:curveshot/ui/widgets/debug_overlay.dart';
import 'package:curveshot/ui/widgets/hud.dart';
import 'package:curveshot/ui/widgets/portrait_frame.dart';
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
  bool _picking = true;
  bool _settingsReady = false;
  late final AppLifecycleListener _lifecycle;

  GameSettings get _settings => ref.read(settingsProvider.notifier).current;

  CurveShotGame _newGame() =>
      CurveShotGame(audio: ref.read(audioServiceProvider), settings: _settings);

  @override
  void initState() {
    super.initState();
    _game.hold(on: true);
    _lifecycle = AppLifecycleListener(
      onInactive: _autoPause,
      onHide: _autoPause,
      onPause: _autoPause,
    );
    unawaited(_initializeSettings());
  }

  Future<void> _initializeSettings() async {
    GameSettings settings;
    try {
      settings = await ref.read(settingsProvider.future);
    } on Object {
      settings = const GameSettings();
    }
    if (!mounted) return;
    _game.settings = settings;
    setState(() {
      _tutorial = !settings.tutorialSeen;
      _settingsReady = true;
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _autoPause() {
    if (!_tutorial && !_picking) _game.pause();
  }

  void _finishTutorial() {
    setState(() => _tutorial = false);
    unawaited(
      ref
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(tutorialSeen: true)),
    );
  }

  void _pickBullet(int index) {
    setState(() => _picking = false);
    final notifier = ref.read(settingsProvider.notifier);
    _game.settings = notifier.current.copyWith(bulletColor: index);
    _game.hold(on: false);
    unawaited(notifier.change((s) => s.copyWith(bulletColor: index)));
  }

  void _playAgain() => setState(() {
    _runId++;
    _game = _newGame()..hold(on: true);
    _picking = true;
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
    final settings = ref.watch(settingsProvider);
    if (!_settingsReady) {
      return const Scaffold(
        backgroundColor: Palette.night,
        body: Center(child: CircularProgressIndicator(color: Palette.cyan)),
      );
    }
    final showFps = settings.value?.showFps ?? false;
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
            const Positioned.fill(child: PortraitFrame()),
            // The HUD hides the moment the run ends, and steps aside for
            // the pause menu (its own pause button would do nothing there).
            ListenableBuilder(
              listenable: Listenable.merge([_game.runOver, _game.pausedMenu]),
              builder: (context, child) => Offstage(
                offstage: _game.runOver.value || _game.pausedMenu.value,
                child: child,
              ),
              child: RepaintBoundary(
                child: Hud(key: ValueKey('hud$_runId'), game: _game),
              ),
            ),
            if (showFps) DebugOverlay(game: _game),
            if (_tutorial)
              Positioned.fill(child: TutorialOverlay(onDone: _finishTutorial))
            else if (_picking)
              Positioned.fill(
                child: BulletPickOverlay(
                  key: ValueKey('pick$_runId'),
                  initial: _settings.bulletColor,
                  onPick: _pickBullet,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
