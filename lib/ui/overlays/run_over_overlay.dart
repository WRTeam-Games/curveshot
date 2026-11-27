import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:flutter/material.dart';

/// Shown when a run ends. Name entry and the leaderboard replace this in M5.
class RunOverOverlay extends StatelessWidget {
  /// Creates the overlay for [game].
  const new({
    required this.game,
    required this.onPlayAgain,
    required this.onTitle,
    super.key,
  });

  /// The finished game.
  final CurveShotGame game;

  /// Starts a new run.
  final VoidCallback onPlayAgain;

  /// Goes back to the title screen.
  final VoidCallback onTitle;

  @override
  Widget build(BuildContext context) {
    final run = game.run;
    return ColoredBox(
      color: Palette.night.withValues(alpha: 0.72),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: FocusTraversalGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'RUN OVER',
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                    color: Palette.white,
                    shadows: neonShadows(Palette.magenta),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${run.bestDistance.floor()} m',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w800,
                    color: Palette.cyan,
                    shadows: neonShadows(Palette.cyan, strength: 0.5),
                  ),
                ),
                const SizedBox(height: 36),
                NeonButton(
                  label: 'Play again',
                  autofocus: true,
                  onPressed: onPlayAgain,
                ),
                const SizedBox(height: 16),
                NeonButton(
                  label: 'Title',
                  color: Palette.magenta,
                  onPressed: onTitle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
