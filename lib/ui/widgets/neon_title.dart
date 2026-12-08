import 'dart:async';
import 'dart:math' as math;

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:flutter/material.dart';

/// The game name as a two-colour neon sign: "Curve" in ice blue, "Shot" in
/// hot pink. Every few seconds one half stutters like a tube warming up.
/// Static when [animate] is false (reduce motion).
class NeonTitle extends StatefulWidget {
  /// Creates the title at [fontSize].
  const new({this.fontSize = 64, this.animate = true, super.key});

  /// Text size.
  final double fontSize;

  /// Run the flicker.
  final bool animate;

  @override
  State<NeonTitle> createState() => _NeonTitleState();
}

class _NeonTitleState extends State<NeonTitle> {
  final math.Random _rng = math.Random();
  Timer? _timer;
  Completer<void>? _stutterWait;
  double _curve = 1;
  double _shot = 1;

  @override
  void initState() {
    super.initState();
    if (widget.animate) _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _stutterWait?.complete();
    _stutterWait = null;
    super.dispose();
  }

  void _schedule() {
    _timer = Timer(Duration(milliseconds: 2500 + _rng.nextInt(3500)), () {
      unawaited(_stutter());
    });
  }

  Future<void> _stutter() async {
    final pink = _rng.nextBool();
    for (final level in const [0.25, 1.0, 0.4, 1.0]) {
      if (!mounted) return;
      setState(() => pink ? _shot = level : _curve = level);
      await _wait(Duration(milliseconds: 50 + _rng.nextInt(70)));
    }
    if (mounted) _schedule();
  }

  Future<void> _wait(Duration duration) {
    final wait = Completer<void>();
    _stutterWait = wait;
    _timer = Timer(duration, () {
      _timer = null;
      _stutterWait = null;
      wait.complete();
    });
    return wait.future;
  }

  TextStyle _style(Color c, double lit) => TextStyle(
    fontSize: widget.fontSize,
    fontWeight: FontWeight.w900,
    letterSpacing: 2,
    height: 1.05,
    color: Color.lerp(c.withValues(alpha: 0.55), Palette.hot(c, 0.45), lit),
    shadows: neonShadows(c, strength: 0.4 + 0.8 * lit),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: 'CurveShot',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(
          softWrap: false,
          TextSpan(
            children: [
              TextSpan(text: 'Curve', style: _style(Palette.cyan, _curve)),
              TextSpan(text: 'Shot', style: _style(Palette.magenta, _shot)),
            ],
          ),
        ),
      ),
    );
  }
}
