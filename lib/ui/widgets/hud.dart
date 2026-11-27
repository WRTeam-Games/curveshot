import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flutter/material.dart';

/// In-game HUD: score, distance, combo with its draining bar, shields and a
/// pause button. Rebuilds only when the game's throttled
/// [CurveShotGame.hud] value changes.
class Hud extends StatelessWidget {
  /// Creates the HUD for [game].
  const new({required this.game, super.key});

  /// The running game.
  final CurveShotGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
        child: ValueListenableBuilder<HudData>(
          valueListenable: game.hud,
          builder: (context, data, _) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: 'Pause',
                iconSize: 40,
                color: Palette.white,
                icon: const Icon(Icons.pause_circle_outline_rounded),
                onPressed: game.pause,
              ),
              const SizedBox(width: 8),
              IgnorePointer(child: _Combo(data: data)),
              const Spacer(),
              IgnorePointer(
                child: Column(
                  children: [
                    Text(
                      '${data.score}',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: Palette.white,
                        shadows: neonShadows(Palette.magenta, strength: 0.6),
                      ),
                    ),
                    Text(
                      '${data.meters} m',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Palette.cyan,
                        shadows: neonShadows(Palette.cyan, strength: 0.3),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IgnorePointer(child: _Shields(count: data.shields)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Combo extends StatelessWidget {
  const new({required this.data});

  final HudData data;

  @override
  Widget build(BuildContext context) {
    final active = data.combo > 1;
    return AnimatedOpacity(
      opacity: active ? 1 : 0.0,
      duration: const Duration(milliseconds: 150),
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'x${data.combo}',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: Palette.gold,
                shadows: neonShadows(Palette.orange, strength: 0.6),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: data.comboFraction,
                minHeight: 8,
                color: Palette.gold,
                backgroundColor: Palette.violet,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shields extends StatelessWidget {
  const new({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count shields left',
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < GameTuning.startingShields; i++)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  i < count ? Icons.shield_rounded : Icons.shield_outlined,
                  size: 38,
                  color: i < count ? Palette.cyan : Palette.muted,
                  shadows: i < count
                      ? neonShadows(Palette.cyan, strength: 0.4)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
