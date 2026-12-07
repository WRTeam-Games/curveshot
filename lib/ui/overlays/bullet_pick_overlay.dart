import 'dart:math' as math;

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shown before every run: a row of neon bullets to pick a colour from.
/// Tapping one launches the run. With no input, the last colour is picked
/// after [GameTuning.bulletPickSeconds], so the booth line keeps moving.
/// Arrow keys move the choice, Enter or Space launches.
class BulletPickOverlay extends StatefulWidget {
  /// Creates the picker, starting on [initial].
  const new({required this.initial, required this.onPick, super.key});

  /// Index of the colour picked last time.
  final int initial;

  /// Called once with the chosen colour index.
  final ValueChanged<int> onPick;

  @override
  State<BulletPickOverlay> createState() => _BulletPickOverlayState();
}

class _BulletPickOverlayState extends State<BulletPickOverlay>
    with SingleTickerProviderStateMixin {
  late int _index = widget.initial.clamp(0, Palette.bulletColors.length - 1);
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(
      milliseconds: (GameTuning.bulletPickSeconds * 1000) ~/ 1,
    ),
  );
  final FocusNode _focus = FocusNode();
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _clock.addStatusListener((s) {
      if (s == AnimationStatus.completed) _pick(_index);
    });
    _clock.forward();
  }

  @override
  void dispose() {
    _clock.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _pick(int i) {
    if (_done) return;
    _done = true;
    widget.onPick(i);
  }

  void _move(int by) {
    final n = Palette.bulletColors.length;
    setState(() => _index = (_index + by + n) % n);
    // Any input restarts the countdown.
    _clock.forward(from: 0);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.keyA) {
      _move(-1);
    } else if (k == LogicalKeyboardKey.arrowRight ||
        k == LogicalKeyboardKey.keyD) {
      _move(1);
    } else if (k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.gameButtonA) {
      _pick(_index);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final color = Palette.bulletColors[_index];
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: ColoredBox(
        color: Palette.night.withValues(alpha: 0.82),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'PICK YOUR BULLET',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                      color: Palette.white,
                      shadows: neonShadows(color),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < Palette.bulletColors.length; i++)
                        _Swatch(
                          color: Palette.bulletColors[i],
                          name: Palette.bulletColorNames[i],
                          selected: i == _index,
                          onTap: () => _pick(i),
                          onHover: () {
                            if (i != _index) _move(i - _index);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  AnimatedBuilder(
                    animation: _clock,
                    builder: (context, _) {
                      final left =
                          (GameTuning.bulletPickSeconds * (1 - _clock.value))
                              .ceil();
                      return Text(
                        'TAP ONE TO LAUNCH  ·  AUTO IN $left',
                        style: TextStyle(
                          fontSize: 18,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w700,
                          color: Palette.white.withValues(alpha: 0.8),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 320,
                    child: AnimatedBuilder(
                      animation: _clock,
                      builder: (context, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: 1 - _clock.value,
                          minHeight: 5,
                          color: color,
                          backgroundColor: Palette.steel,
                        ),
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

class _Swatch extends StatelessWidget {
  const new({
    required this.color,
    required this.name,
    required this.selected,
    required this.onTap,
    required this.onHover,
  });

  final Color color;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHover(),
      child: Semantics(
        button: true,
        label: '$name bullet',
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 130,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: color.withValues(alpha: selected ? 0.16 : 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: color.withValues(alpha: selected ? 1 : 0.35),
                width: selected ? 2.5 : 1.5,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.55),
                        blurRadius: 28,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              children: [
                AnimatedScale(
                  scale: selected ? 1.15 : 0.9,
                  duration: const Duration(milliseconds: 160),
                  child: CustomPaint(
                    size: const Size(96, 40),
                    painter: _BulletIcon(color),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  name.toUpperCase(),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: selected ? Palette.white : Palette.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small neon bullet with a short trail, pointing right.
class _BulletIcon extends CustomPainter {
  new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final trail = Paint()
      ..shader = LinearGradient(
        colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.8)],
      ).createShader(Rect.fromLTWH(0, cy - 3, size.width * 0.5, 6));
    canvas.drawRRect(
      RRect.fromLTRBR(
        0,
        cy - 2.5,
        size.width * 0.5,
        cy + 2.5,
        const Radius.circular(3),
      ),
      trail,
    );
    final body = Path()
      ..moveTo(size.width * 0.45, cy - 8)
      ..lineTo(size.width * 0.7, cy - 8)
      ..cubicTo(
        size.width * 0.82,
        cy - 8,
        size.width * 0.92,
        cy - 2,
        size.width,
        cy,
      )
      ..cubicTo(
        size.width * 0.92,
        cy + 2,
        size.width * 0.82,
        cy + 8,
        size.width * 0.7,
        cy + 8,
      )
      ..lineTo(size.width * 0.45, cy + 8)
      ..close();
    canvas
      ..drawPath(
        body,
        Paint()
          ..color = color.withValues(alpha: 0.7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      )
      ..drawPath(body, Paint()..color = Palette.night)
      ..drawPath(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Palette.hot(color, 0.45),
      )
      ..drawLine(
        Offset(size.width * 0.5, cy - math.min(4, size.height)),
        Offset(size.width * 0.88, cy - 1),
        Paint()
          ..strokeWidth = 1.5
          ..color = Palette.white.withValues(alpha: 0.7),
      );
  }

  @override
  bool shouldRepaint(_BulletIcon old) => old.color != color;
}
