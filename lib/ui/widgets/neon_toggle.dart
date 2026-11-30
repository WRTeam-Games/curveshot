import 'package:curveshot/app/palette.dart';
import 'package:flutter/material.dart';

/// A labelled setting: name and a short hint, with the control on the right
/// or, when [stacked], underneath (for sliders).
class SettingRow extends StatelessWidget {
  /// Creates a row with [label] and a [control].
  const new({
    required this.label,
    required this.control,
    this.hint,
    this.trailing,
    this.stacked = false,
    super.key,
  });

  /// Row label.
  final String label;

  /// One short line explaining the setting.
  final String? hint;

  /// The control.
  final Widget control;

  /// Small widget after the label (for example a value readout).
  final Widget? trailing;

  /// Puts the control on its own line under the label.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Palette.white,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(
            hint!,
            style: const TextStyle(fontSize: 15, color: Palette.muted),
          ),
        ],
      ],
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: Palette.steel.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Palette.rim.withValues(alpha: 0.14)),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [text, const SizedBox(height: 6), control],
            )
          : Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: 12),
                control,
              ],
            ),
    );
  }
}
