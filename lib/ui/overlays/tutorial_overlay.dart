import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The first-run tutorial: four numbered tips on one screen, all the same
/// size, sliding in one after another. Tap anywhere or press Start to
/// begin.
class TutorialOverlay extends StatefulWidget {
  /// Creates the tutorial.
  const new({required this.onDone, super.key});

  /// Starts the run.
  final VoidCallback onDone;

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

/// Every card is this size, whatever its text, so the row (or the two by
/// two grid upright) lines up exactly.
const double _cardWidth = 228;
const double _cardHeight = 264;
const double _gap = 24;

const List<_TipData> _tips = [
  _TipData(
    icon: Icons.touch_app_rounded,
    color: Palette.cyan,
    title: 'TAP',
    words: [('to flip ', null), ('gravity', Palette.cyan)],
  ),
  _TipData(
    icon: Icons.gps_fixed_rounded,
    color: Palette.enemy,
    title: 'HIT',
    words: [
      ('red robots', Palette.enemy),
      (' and ', null),
      ('gold targets', Palette.gold),
    ],
  ),
  _TipData(
    icon: Icons.front_hand_rounded,
    color: Palette.friend,
    title: 'SPARE',
    words: [('civilians with ', null), ('halos', Palette.friend)],
  ),
  _TipData(
    icon: Icons.warning_amber_rounded,
    color: Palette.hazard,
    title: 'DODGE',
    words: [
      ('anything ', null),
      ('pink', Palette.hazard),
      ('. It hurts!', null),
    ],
  ),
];

class _TutorialOverlayState extends State<TutorialOverlay>
    with SingleTickerProviderStateMixin {
  /// Takes the keyboard from the game widget, so Enter or Space starts.
  final FocusNode _focus = FocusNode(debugLabel: 'tutorial');

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.isAnimating || _intro.isCompleted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _intro.value = 1;
    } else {
      _intro.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.gameButtonA) {
      widget.onDone();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _focus.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final tall = size.height > size.width;
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onDone,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.1,
              colors: [
                Palette.navy.withValues(alpha: 0.82),
                Palette.night.withValues(alpha: 0.94),
              ],
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Reveal(animation: _intro, start: 0, child: _heading()),
                    const SizedBox(height: 32),
                    // Four in a row on a wide screen, two by two upright.
                    if (tall)
                      Column(
                        children: [
                          _row(0, 2),
                          const SizedBox(height: _gap),
                          _row(2, 4),
                        ],
                      )
                    else
                      _row(0, 4),
                    const SizedBox(height: 36),
                    _Reveal(
                      animation: _intro,
                      start: 0.55,
                      child: Column(
                        children: [
                          NeonButton(
                            label: 'Start',
                            autofocus: true,
                            onPressed: widget.onDone,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'or tap anywhere',
                            style: TextStyle(
                              fontSize: 16,
                              letterSpacing: 2,
                              color: Palette.muted.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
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

  Widget _heading() {
    return Column(
      children: [
        Text(
          'HOW TO PLAY',
          style: TextStyle(
            fontSize: 46,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
            color: Palette.white,
            shadows: neonShadows(Palette.magenta),
          ),
        ),
        const SizedBox(height: 10),
        // A short cyan-to-pink rule under the heading.
        Container(
          width: 140,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
              colors: [Palette.cyan, Palette.magenta],
            ),
            boxShadow: [
              BoxShadow(
                color: Palette.magenta.withValues(alpha: 0.5),
                blurRadius: 10,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(int from, int to) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = from; i < to; i++) ...[
          if (i > from) const SizedBox(width: _gap),
          _Reveal(
            animation: _intro,
            start: 0.1 + i * 0.1,
            child: _Tip(step: i + 1, data: _tips[i]),
          ),
        ],
      ],
    );
  }
}

/// Fades and lifts [child] in over part of [animation], from [start].
class _Reveal extends StatelessWidget {
  const new({
    required this.animation,
    required this.start,
    required this.child,
  });

  final Animation<double> animation;
  final double start;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(
        start,
        (start + 0.45).clamp(0, 1),
        curve: Curves.easeOutCubic,
      ),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class _TipData {
  const new({
    required this.icon,
    required this.color,
    required this.title,
    required this.words,
  });

  final IconData icon;
  final Color color;
  final String title;

  /// The line under the title; words with a colour are lit in it.
  final List<(String, Color?)> words;
}

class _Tip extends StatelessWidget {
  const new({required this.step, required this.data});

  final int step;
  final _TipData data;

  @override
  Widget build(BuildContext context) {
    final color = data.color;
    return Container(
      width: _cardWidth,
      height: _cardHeight,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.9), width: 2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // Solid, so the glow around the card stays outside it.
          colors: [
            Color.alphaBlend(color.withValues(alpha: 0.16), Palette.night),
            Color.alphaBlend(color.withValues(alpha: 0.04), Palette.night),
          ],
        ),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.22), blurRadius: 20),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The step number, small, in the corner.
          Positioned(
            left: 0,
            top: 0,
            child: Text(
              '0$step',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: color.withValues(alpha: 0.7),
              ),
            ),
          ),
          Column(
            children: [
              const SizedBox(height: 4),
              _badge(color),
              const SizedBox(height: 14),
              Text(
                data.title,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: color,
                  shadows: neonShadows(color, strength: 0.5),
                ),
              ),
              const SizedBox(height: 10),
              // The description always sits in the same two-line slot, so
              // every card's text starts at the same height.
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      for (final (word, lit) in data.words)
                        TextSpan(
                          text: word,
                          style: lit == null
                              ? null
                              : TextStyle(
                                  color: lit,
                                  fontWeight: FontWeight.w800,
                                ),
                        ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    height: 1.35,
                    color: Palette.white.withValues(alpha: 0.88),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The icon in a glowing round badge.
  Widget _badge(Color color) {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(color.withValues(alpha: 0.14), Palette.night),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18),
        ],
      ),
      child: Icon(data.icon, size: 46, color: color),
    );
  }
}
