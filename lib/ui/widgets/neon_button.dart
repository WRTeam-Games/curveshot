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

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final lit = _enabled && (_focused || _hovered);
    final color = _enabled ? widget.color : Palette.muted;
    return FocusableActionDetector(
      enabled: _enabled,
      autofocus: widget.autofocus,
      mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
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
          child: AnimatedScale(
            scale: _pressed ? 0.96 : (lit ? 1.04 : 1),
            duration: const Duration(milliseconds: 120),
            child: AnimatedContainer(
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
                    color.withValues(alpha: lit ? 0.32 : 0.14),
                    color.withValues(alpha: lit ? 0.12 : 0.03),
                  ],
                ),
                shape: BeveledRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: _enabled
                        ? Palette.hot(color, lit ? 0.45 : 0.1)
                        : color.withValues(alpha: 0.4),
                    width: lit ? 2.5 : 2,
                  ),
                ),
                shadows: _enabled
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: lit ? 0.7 : 0.35),
                          blurRadius: lit ? 28 : 16,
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
                  letterSpacing: 4,
                  shadows: _enabled ? neonShadows(color, strength: 0.5) : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
