import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:flutter/material.dart';

/// Shared neon background, title and back button for menu screens.
class ScreenFrame extends StatelessWidget {
  /// Creates a frame titled [title] around [child].
  const new({
    required this.title,
    required this.child,
    this.actions = const [],
    super.key,
  });

  /// Big heading.
  final String title;

  /// Screen content.
  final Widget child;

  /// Extra widgets on the right of the heading.
  final List<Widget> actions;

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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FocusTraversalGroup(
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        iconSize: 34,
                        color: Palette.white,
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            color: Palette.white,
                            shadows: neonShadows(
                              Palette.magenta,
                              strength: 0.6,
                            ),
                          ),
                        ),
                      ),
                      ...actions,
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1000),
                        child: child,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
