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
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 600;
        final backButton = OutlinedButton.icon(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 26),
          label: const Text('BACK'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Palette.cyan,
            shape: BeveledRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            side: BorderSide(
              color: Palette.cyan.withValues(alpha: 0.7),
              width: 1.5,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            textStyle: const TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        );
        final heading = Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 30 : 44,
                fontWeight: FontWeight.w900,
                letterSpacing: compact ? 3 : 6,
                color: Palette.white,
                shadows: neonShadows(Palette.magenta, strength: 0.6),
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: compact ? 12 : 16,
                  letterSpacing: compact ? 1 : 2,
                  color: Palette.muted,
                ),
              ),
          ],
        );

        return Column(
          children: [
            if (compact) ...[
              Row(children: [backButton, const Spacer(), ...actions]),
              const SizedBox(height: 8),
              heading,
            ] else
              Row(
                children: [
                  SizedBox(
                    width: 160,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: backButton,
                    ),
                  ),
                  Expanded(child: heading),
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
      },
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
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(Palette.ground, accent, 0.06)!.withValues(alpha: 0.92),
            Palette.ground.withValues(alpha: 0.88),
          ],
        ),
        // Cut corners, like the buttons.
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: accent.withValues(alpha: 0.7), width: 1.5),
        ),
        shadows: [
          BoxShadow(color: accent.withValues(alpha: 0.18), blurRadius: 26),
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

/// A still synthwave backdrop behind menu screens, matching the game: a
/// faint sky grid, a pink glow along the horizon and a perspective grid
/// floor fading toward it.
class _GridPainter extends CustomPainter {
  const new();

  static final Paint _sky = Paint()
    ..color = const Color(0xFF14204A).withValues(alpha: 0.3)
    ..strokeWidth = 1;
  static final Paint _floor = Paint()
    ..color = Palette.magenta.withValues(alpha: 0.22)
    ..strokeWidth = 1.2;
  static final Paint _glow = Paint()
    ..color = Palette.magenta.withValues(alpha: 0.28)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);

  @override
  void paint(Canvas canvas, Size size) {
    final horizon = size.height * 0.7;
    const step = 64.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, horizon), _sky);
    }
    for (var y = step / 2; y < horizon; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _sky);
    }
    canvas.drawRect(
      Rect.fromLTRB(0, horizon - 14, size.width, horizon + 14),
      _glow,
    );
    final depth = size.height - horizon;
    for (var i = 1; i <= 9; i++) {
      final k = i / 9;
      final y = horizon + depth * k * k;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _floor);
    }
    final cx = size.width / 2;
    for (var i = -12; i <= 12; i++) {
      canvas.drawLine(
        Offset(cx + i * size.width * 0.012, horizon),
        Offset(cx + i * size.width * 0.12, size.height),
        _floor,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}
