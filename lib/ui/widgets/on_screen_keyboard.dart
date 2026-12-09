import 'package:curveshot/app/palette.dart';
import 'package:flutter/material.dart';

/// A big on-screen keyboard for name entry. Works with touch and mouse;
/// physical keyboards are handled by the caller.
class OnScreenKeyboard extends StatelessWidget {
  /// Creates the keyboard.
  const new({
    required this.onKey,
    required this.onBackspace,
    required this.onDone,
    super.key,
  });

  /// A character key was pressed.
  final ValueChanged<String> onKey;

  /// Backspace was pressed.
  final VoidCallback onBackspace;

  /// OK was pressed.
  final VoidCallback onDone;

  static const List<String> _rows = [
    '1234567890',
    'QWERTYUIOP',
    'ASDFGHJKL',
    'ZXCVBNM',
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final keyW = ((constraints.maxWidth - 11 * 6) / 10).clamp(28.0, 64.0);
        Widget key(
          String label,
          VoidCallback onTap, {
          double width = 1,
          Color? color,
          IconData? icon,
        }) => _Key(
          label: label,
          icon: icon,
          onTap: onTap,
          width: keyW * width + (width - 1) * 6,
          color: color,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final row in _rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final ch in row.split(''))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: key(ch, () => onKey(ch)),
                      ),
                  ],
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // An icon, not the ⌫ character: Orbitron has no such glyph,
                // and offline there is no fallback font to borrow it from.
                key(
                  'Delete',
                  onBackspace,
                  width: 2,
                  color: Palette.magenta,
                  icon: Icons.backspace_outlined,
                ),
                const SizedBox(width: 6),
                key('SPACE', () => onKey(' '), width: 4),
                const SizedBox(width: 6),
                key('OK', onDone, width: 2.4, color: Palette.gold),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Key extends StatelessWidget {
  const new({
    required this.label,
    required this.onTap,
    required this.width,
    this.color,
    this.icon,
  });

  final String label;

  /// Drawn instead of [label], which then only names the key for screen
  /// readers.
  final IconData? icon;
  final VoidCallback onTap;
  final double width;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Palette.cyan;
    final shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: c.withValues(alpha: 0.85), width: 1.5),
    );
    return Material(
      color: c.withValues(alpha: 0.1),
      shape: shape,
      child: InkWell(
        customBorder: shape,
        splashColor: c.withValues(alpha: 0.35),
        highlightColor: c.withValues(alpha: 0.2),
        // Keys are activated by touch or mouse only; the physical keyboard
        // types directly, so keep them out of focus traversal.
        canRequestFocus: false,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: 52,
          child: Center(
            child: icon != null
                ? Icon(
                    icon,
                    size: 24,
                    color: Palette.white,
                    semanticLabel: label,
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Palette.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
