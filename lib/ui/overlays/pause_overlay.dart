import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:flutter/material.dart';

/// Pause menu: Resume, End run, Settings, Quit to title.
class PauseOverlay extends StatelessWidget {
  /// Creates the pause menu.
  const new({
    required this.onResume,
    required this.onEndRun,
    required this.onSettings,
    required this.onQuit,
    super.key,
  });

  /// Resumes the run.
  final VoidCallback onResume;

  /// Ends the run and goes to name entry.
  final VoidCallback onEndRun;

  /// Opens settings.
  final VoidCallback onSettings;

  /// Leaves to the title screen without saving.
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.night.withValues(alpha: 0.78),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: FocusTraversalGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/branding/logo_foreground.png',
                  height: 90,
                  excludeFromSemantics: true,
                ),
                Text(
                  'PAUSED',
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    color: Palette.white,
                    shadows: neonShadows(Palette.cyan),
                  ),
                ),
                const SizedBox(height: 32),
                NeonButton(
                  label: 'Resume',
                  autofocus: true,
                  onPressed: onResume,
                ),
                const SizedBox(height: 14),
                NeonButton(
                  label: 'End run',
                  color: Palette.gold,
                  onPressed: onEndRun,
                ),
                const SizedBox(height: 14),
                NeonButton(
                  label: 'Settings',
                  color: Palette.magenta,
                  onPressed: onSettings,
                ),
                const SizedBox(height: 14),
                NeonButton(
                  label: 'Quit to title',
                  color: Palette.magenta,
                  onPressed: onQuit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
