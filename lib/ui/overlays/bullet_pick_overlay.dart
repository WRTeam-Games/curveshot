import 'dart:math' as math;

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/ui/widgets/bullet_icon.dart';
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
    with TickerProviderStateMixin {
  late int _index = widget.initial.clamp(0, Palette.bulletColors.length - 1);
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(
      milliseconds: (GameTuning.bulletPickSeconds * 1000) ~/ 1,
    ),
  );
  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();
  final FocusNode _focus = FocusNode();
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _clock.addStatusListener((s) {
      if (s == AnimationStatus.completed) _pick(_index);
    });
    _clock.forward();
    // The game widget holds keyboard focus, so `autofocus` alone never
    // moves it here. Take it once the overlay is on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_done) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    _flight.dispose();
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
    final tail = color == Palette.magenta ? Palette.cyan : Palette.magenta;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: ColoredBox(
        color: Palette.night.withValues(alpha: 0.86),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'PICK YOUR BULLET',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                      color: Palette.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Big live preview: the chosen bullet curving along its
                  // trail, the way it will fly. Tapping it launches.
                  GestureDetector(
                    onTap: () => _pick(_index),
                    child: Container(
                      width: 620,
                      height: 170,
                      decoration: ShapeDecoration(
                        color: Palette.navy.withValues(alpha: 0.7),
                        shape: BeveledRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: color.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: AnimatedBuilder(
                        animation: _flight,
                        builder: (context, _) => CustomPaint(
                          painter: _FlightPainter(
                            color: color,
                            tail: tail,
                            t: _flight.value,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      Palette.bulletColorNames[_index].toUpperCase(),
                      key: ValueKey(_index),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 8,
                        color: Palette.hot(color, 0.25),
                        shadows: neonShadows(color, strength: 0.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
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
                  const SizedBox(height: 22),
                  AnimatedBuilder(
                    animation: _clock,
                    builder: (context, _) {
                      final left =
                          (GameTuning.bulletPickSeconds * (1 - _clock.value))
                              .ceil();
                      return Column(
                        children: [
                          Text(
                            'TAP A COLOUR TO LAUNCH  ·  AUTO IN $left',
                            style: TextStyle(
                              fontSize: 16,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                              color: Palette.white.withValues(alpha: 0.75),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: 360,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: 1 - _clock.value,
                                minHeight: 4,
                                color: color,
                                backgroundColor: Palette.steel,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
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
          child: SizedBox(
            width: 104,
            child: Column(
              children: [
                AnimatedScale(
                  scale: selected ? 1.12 : 0.92,
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutBack,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 76,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          color.withValues(alpha: selected ? 0.32 : 0.12),
                          Palette.night.withValues(alpha: 0.9),
                        ],
                      ),
                      border: Border.all(
                        color: selected
                            ? Palette.hot(color, 0.3)
                            : color.withValues(alpha: 0.4),
                        width: selected ? 3 : 1.5,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.35),
                                blurRadius: 16,
                              ),
                            ]
                          : null,
                    ),
                    child: BulletIcon(color: color, width: 50, trail: false),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name.toUpperCase(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: selected ? Palette.hot(color, 0.3) : Palette.muted,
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

/// The preview: a dotted lane, and the bullet riding a gentle S-curve
/// left to right on a loop, with a ribbon trail fading from [tail] into
/// [color] like the real one.
class _FlightPainter extends CustomPainter {
  new({required this.color, required this.tail, required this.t});

  final Color color;
  final Color tail;
  final double t;

  Offset _at(Size s, double u) {
    final x = s.width * (-0.1 + 1.2 * u);
    final y = s.height * (0.5 + 0.28 * math.sin(u * math.pi * 2.2));
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final lane = Paint()
      ..color = Palette.blue.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var y = 20.0; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), lane);
    }
    // Trail: short segments from 0.32 of the loop behind the bullet.
    const steps = 28;
    final head = t;
    for (var i = 0; i < steps; i++) {
      final a = head - 0.32 * (1 - i / steps);
      final b = head - 0.32 * (1 - (i + 1) / steps);
      if (b <= 0) continue;
      final k = i / steps;
      final paint = Paint()
        ..color = Color.lerp(tail, color, k)!.withValues(alpha: 0.15 + 0.7 * k)
        ..strokeWidth = 2 + 7 * k
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(_at(size, math.max(0, a)), _at(size, b), paint);
    }
    // The bullet, turned to follow the curve.
    final p = _at(size, head);
    final q = _at(size, head + 0.002);
    final angle = math.atan2(q.dy - p.dy, q.dx - p.dx);
    const w = 96.0;
    canvas
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate(angle)
      ..translate(-w * 0.95, -w / 4.8);
    BulletIconPainter(
      color,
      trail: false,
    ).paint(canvas, const Size(w, w / 2.4));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlightPainter old) =>
      old.t != t || old.color != color || old.tail != tail;
}
