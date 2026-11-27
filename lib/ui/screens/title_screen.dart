import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/ui/screens/game_screen.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:flutter/material.dart';

/// The title screen: logo, Play, Leaderboard and Settings.
///
/// The attract-mode background (auto-pilot bullet) arrives in M5.
class TitleScreen extends StatelessWidget {
  /// Creates the title screen.
  const new({super.key});

  /// Route name.
  static const String routeName = '/';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.night, Palette.navy, Palette.violet],
            stops: [0, 0.55, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: FocusTraversalGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/branding/logo_foreground.png',
                      height: 150,
                      semanticLabel: 'Curveshot logo',
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      child: Text(
                        'CURVESHOT',
                        style: TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          letterSpacing: 8,
                          color: Palette.white,
                          shadows: neonShadows(Palette.magenta),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'TAP TO FLIP GRAVITY',
                      style: TextStyle(
                        fontSize: 14,
                        letterSpacing: 6,
                        color: Palette.cyan,
                        shadows: neonShadows(Palette.cyan, strength: 0.4),
                      ),
                    ),
                    const SizedBox(height: 40),
                    NeonButton(
                      label: 'Play',
                      autofocus: true,
                      onPressed: () =>
                          Navigator.of(context).pushNamed(GameScreen.routeName),
                    ),
                    const SizedBox(height: 16),
                    const NeonButton(
                      label: 'Leaderboard',
                      color: Palette.magenta,
                      onPressed: null,
                    ),
                    const SizedBox(height: 16),
                    const NeonButton(
                      label: 'Settings',
                      color: Palette.magenta,
                      onPressed: null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
