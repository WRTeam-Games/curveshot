import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flutter/material.dart';

/// In-game HUD: distance and shields. Rebuilds only when the game's
/// throttled [CurveShotGame.hud] value changes.
class Hud extends StatelessWidget {
  /// Creates the HUD for [game].
  const new({required this.game, super.key});

  /// The running game.
  final CurveShotGame game;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(72, 12, 20, 0),
          child: ValueListenableBuilder<HudData>(
            valueListenable: game.hud,
            builder: (context, data, _) => Row(
              children: [
                const Spacer(),
                Text(
                  '${data.meters} m',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: Palette.white,
                    shadows: neonShadows(Palette.cyan, strength: 0.6),
                  ),
                ),
                const Spacer(),
                _Shields(count: data.shields),
              ],
            ),
          ),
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(
                i < count ? Icons.shield_rounded : Icons.shield_outlined,
                size: 34,
                color: i < count ? Palette.cyan : Palette.muted,
                shadows: i < count
                    ? neonShadows(Palette.cyan, strength: 0.4)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
