import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:flutter/material.dart';

/// Width at which menu screens switch from one column to a wide layout.
const double wideLayoutBreakpoint = 900;

/// Shared neon background, title and back button for menu screens.
///
/// Content is laid out on a wide (landscape) canvas up to [maxWidth].
class ScreenFrame extends StatelessWidget {
  /// Creates a frame titled [title] around [child].
  const new({
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.maxWidth = 1440,
    super.key,
  });

  /// Big heading.
  final String title;

  /// Small line under the heading.
  final String? subtitle;

  /// Screen content.
  final Widget child;

  /// Extra widgets on the right of the heading.
  final List<Widget> actions;

  /// Widest the content grows on big screens.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.night, Palette.navy, Palette.violet],
            stops: [0, 0.6, 1],
          ),
        ),
        child: CustomPaint(
          painter: const _GridPainter(),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: FocusTraversalGroup(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Column(
                      children: [
                        _Header(
                          title: title,
                          subtitle: subtitle,
                          actions: actions,
                        ),
                        const SizedBox(height: 20),
                        Expanded(child: child),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.actions,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 160,
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded, size: 26),
                  label: const Text('BACK'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Palette.white,
                    side: BorderSide(
                      color: Palette.white.withValues(alpha: 0.4),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                      color: Palette.white,
                      shadows: neonShadows(Palette.magenta, strength: 0.6),
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        letterSpacing: 2,
                        color: Palette.muted,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 160,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Palette.cyan.withValues(alpha: 0),
                Palette.cyan.withValues(alpha: 0.8),
                Palette.magenta.withValues(alpha: 0.8),
                Palette.magenta.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A dark steel panel with a cyan rim, the same material as the level.
class NeonPanel extends StatelessWidget {
  /// Creates a panel headed [title] around [child].
  const new({
    required this.child,
    this.title,
    this.icon,
    this.accent = Palette.cyan,
    this.padding = const EdgeInsets.all(20),
    this.fill = false,
    super.key,
  });

  /// Lets [child] fill the panel's height (for scrolling lists inside a
  /// bounded panel). Leave false inside scroll views.
  final bool fill;

  /// Small heading at the top of the panel.
  final String? title;

  /// Icon next to the heading.
  final IconData? icon;

  /// Rim and heading colour.
  final Color accent;

  /// Inner padding.
  final EdgeInsets padding;

  /// Panel content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Palette.ground.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.5),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.12), blurRadius: 24),
        ],
      ),
      padding: padding,
      child: Column(
        mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: accent, size: 22),
                  const SizedBox(width: 10),
                ],
                Text(
                  title!,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          if (fill) Expanded(child: child) else child,
        ],
      ),
    );
  }
}

/// A faint perspective-free grid behind menu screens, like the game's sky.
class _GridPainter extends CustomPainter {
  const new();

  static final Paint _paint = Paint()
    ..color = const Color(0xFF1A0F3A).withValues(alpha: 0.35)
    ..strokeWidth = 1;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 64.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), _paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}
