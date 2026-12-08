import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/play_band.dart';
import 'package:flutter/material.dart';

/// Fills the free space around the play band on a tall screen (a phone
/// held upright): neon rails along the band's edges, and below it a hint
/// that a tap anywhere flips. Draws nothing in landscape. Never takes
/// input, so taps reach the game.
class PortraitFrame extends StatelessWidget {
  /// Creates the frame.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final band = PlayBand.fit(box.maxWidth, box.maxHeight);
          if (!band.isPortrait) return const SizedBox.shrink();
          final roomBelow = box.maxHeight - band.bottom;
          return Stack(
            children: [
              _rail(band.top - 2, Palette.cyan),
              _rail(band.bottom, Palette.magenta),
              if (roomBelow > 120)
                Positioned(
                  left: 0,
                  right: 0,
                  top: band.bottom,
                  bottom: 0,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.touch_app_rounded,
                            size: 56,
                            color: Palette.cyan.withValues(alpha: 0.85),
                            shadows: neonShadows(Palette.cyan, strength: 0.5),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'TAP ANYWHERE TO FLIP',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              letterSpacing: 4,
                              fontWeight: FontWeight.w800,
                              color: Palette.white.withValues(alpha: 0.85),
                              shadows: neonShadows(
                                Palette.magenta,
                                strength: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Turn your phone for a bigger view',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Palette.muted.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _rail(double y, Color c) => Positioned(
    left: 0,
    right: 0,
    top: y,
    height: 2,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.hot(c, 0.4),
        boxShadow: [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 10)],
      ),
    ),
  );
}
