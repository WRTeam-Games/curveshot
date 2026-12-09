import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:flutter/material.dart';

/// A custom-drawn glowing button that works with touch, mouse, keyboard and
/// gamepad focus traversal.
class NeonButton extends StatefulWidget {
  /// Creates a neon button. A null [onPressed] shows it disabled.
  const new({
    required this.label,
    required this.onPressed,
    this.color = Palette.cyan,
    this.autofocus = false,
    this.width = 260,
    this.pulse = false,
    super.key,
  });

  /// Button text.
  final String label;

  /// Called on tap or activation. Null disables the button.
  final VoidCallback? onPressed;

  /// Neon colour.
  final Color color;

  /// Whether this button takes focus first.
  final bool autofocus;

  /// Fixed width.
  final double width;

  /// Breathe softly all the time, to invite a tap. Off with reduce motion.
  final bool pulse;

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton> with TickerProviderStateMixin {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  /// The slow breath behind [NeonButton.pulse].
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  /// A light sweeping across the face when the pointer arrives.
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  bool get _enabled => widget.onPressed != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreath();
  }

  @override
  void didUpdateWidget(NeonButton old) {
    super.didUpdateWidget(old);
    _syncBreath();
  }

  void _syncBreath() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.pulse && _enabled && !still) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath
        ..stop()
        ..value = 0;
    }
  }

  void _hover(bool on) {
    setState(() => _hovered = on);
    if (on && _enabled) _shine.forward(from: 0);
  }

  @override
  void dispose() {
    _breath.dispose();
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lit = _enabled && (_focused || _hovered);
    final color = _enabled ? widget.color : Palette.muted;
    const shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    return FocusableActionDetector(
      enabled: _enabled,
      autofocus: widget.autofocus,
      mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      onShowHoverHighlight: _hover,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed?.call();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        enabled: _enabled,
        label: widget.label,
        excludeSemantics: true,
        child: GestureDetector(
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: AnimatedBuilder(
            animation: _breath,
            builder: (context, child) {
              // 0 to 1 and back, eased, so the glow breathes rather than
              // blinks hard. Hover and focus take over from it.
              final b = lit
                  ? 0.0
                  : Curves.easeInOutSine.transform(_breath.value);
              return Transform.scale(scale: 1 + 0.025 * b, child: child);
            },
            child: AnimatedScale(
              scale: _pressed ? 0.96 : (lit ? 1.06 : 1),
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutBack,
              child: Stack(
                children: [
                  AnimatedBuilder(
                    animation: _breath,
                    builder: (context, _) {
                      final b = lit
                          ? 0.0
                          : Curves.easeInOutSine.transform(_breath.value);
                      return _face(color, lit, b, shape);
                    },
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipPath(
                        clipper: const ShapeBorderClipper(shape: shape),
                        child: AnimatedBuilder(
                          animation: _shine,
                          builder: (context, _) => _sheen(_shine.value),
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

  /// A slanted band of light crossing the face, left to right, at [t].
  Widget _sheen(double t) {
    if (t <= 0 || t >= 1) return const SizedBox.shrink();
    return FractionalTranslation(
      translation: Offset(-1 + 2 * Curves.easeInOutCubic.transform(t), 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-0.6, -1),
            end: const Alignment(0.6, 1),
            colors: [
              Palette.white.withValues(alpha: 0),
              Palette.white.withValues(alpha: 0.28),
              Palette.white.withValues(alpha: 0),
            ],
            stops: const [0.3, 0.5, 0.7],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  /// The button itself; [b] is the idle breath, 0 to 1.
  Widget _face(Color color, bool lit, double b, ShapeBorder shape) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: widget.width,
      padding: const EdgeInsets.symmetric(vertical: 15),
      // Chamfered corners read as sharper and more "arcade" than
      // round ones.
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: lit ? 0.38 : 0.14 + 0.08 * b),
            color.withValues(alpha: lit ? 0.14 : 0.03 + 0.03 * b),
          ],
        ),
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: _enabled
                ? Palette.hot(color, lit ? 0.55 : 0.1 + 0.3 * b)
                : color.withValues(alpha: 0.4),
            width: lit ? 3 : 2,
          ),
        ),
        shadows: _enabled
            ? [
                BoxShadow(
                  color: color.withValues(alpha: lit ? 0.6 : 0.2 + 0.22 * b),
                  blurRadius: lit ? 26 : 10 + 10 * b,
                  spreadRadius: lit ? 2 : 0,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        widget.label.toUpperCase(),
        style: TextStyle(
          color: _enabled ? Palette.white : Palette.muted,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: lit ? 5 : 4,
          shadows: _enabled
              ? neonShadows(color, strength: lit ? 0.9 : 0.5 + 0.3 * b)
              : null,
        ),
      ),
    );
  }
}
