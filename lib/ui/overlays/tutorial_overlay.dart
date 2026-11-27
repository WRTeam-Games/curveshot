import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:flutter/material.dart';

/// The first-run tutorial: three tips on one screen. Tap anywhere or press
/// Start to begin.
class TutorialOverlay extends StatelessWidget {
  /// Creates the tutorial.
  const new({required this.onDone, super.key});

  /// Starts the run.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onDone,
      child: ColoredBox(
        color: Palette.night.withValues(alpha: 0.85),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'HOW TO PLAY',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: Palette.white,
                    shadows: neonShadows(Palette.magenta),
                  ),
                ),
                const SizedBox(height: 28),
                const Wrap(
                  spacing: 24,
                  runSpacing: 24,
                  alignment: WrapAlignment.center,
                  children: [
                    _Tip(
                      icon: Icons.touch_app_rounded,
                      color: Palette.cyan,
                      title: 'TAP',
                      text: 'to flip gravity',
                    ),
                    _Tip(
                      icon: Icons.gps_fixed_rounded,
                      color: Color(0xFFFF5A3C),
                      title: 'HIT',
                      text: 'the red ones with visors',
                    ),
                    _Tip(
                      icon: Icons.front_hand_rounded,
                      color: Color(0xFF7DF3FF),
                      title: 'AVOID',
                      text: 'the blue ones with halos',
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                NeonButton(label: 'Start', autofocus: true, onPressed: onDone),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const new({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
        color: color.withValues(alpha: 0.08),
      ),
      child: Column(
        children: [
          Icon(icon, size: 64, color: color),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, color: Palette.white),
          ),
        ],
      ),
    );
  }
}
