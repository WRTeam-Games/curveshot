import 'package:curveshot/app/palette.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flutter/material.dart';

/// Shows fps, live counts, pool sizes and difficulty values.
class DebugOverlay extends StatelessWidget {
  /// Creates the overlay for [game].
  const new({required this.game, super.key});

  /// The running game.
  final CurveShotGame game;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(8),
          color: Palette.night.withValues(alpha: 0.7),
          child: ValueListenableBuilder<DebugStats>(
            valueListenable: game.debugStats,
            builder: (context, s, _) => Text(
              'fps ${s.fps}  speed ${s.speed}  clearance ${s.clearance}\n'
              'chunks ${s.chunks}  obstacles ${s.obstacles}  '
              'actors ${s.actors}\n'
              'pools: obstacles ${s.obstaclePool}  actors ${s.actorPool}',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                color: Palette.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
