import 'package:curveshot/app/palette.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/overlays/run_over_overlay.dart';
import 'package:curveshot/ui/widgets/hud.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hosts the Flame game.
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

  CurveShotGame _newGame() =>
      CurveShotGame(audio: ref.read(audioServiceProvider));

  void _playAgain() => setState(() {
    _runId++;
    _game = _newGame();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.night,
      body: Stack(
        children: [
          Positioned.fill(
            child: GameWidget<CurveShotGame>(
              key: ValueKey(_runId),
              game: _game,
              overlayBuilderMap: {
                CurveShotGame.runOverOverlay: (context, game) => RunOverOverlay(
                  game: game,
                  onPlayAgain: _playAgain,
                  onTitle: () => Navigator.of(context).maybePop(),
                ),
              },
            ),
          ),
          Hud(key: ValueKey('hud$_runId'), game: _game),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  tooltip: 'Back to title',
                  color: Palette.white,
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
