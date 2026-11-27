import 'package:curveshot/app/palette.dart';
import 'package:flutter/material.dart';

/// A labelled row for the settings screen.
class SettingRow extends StatelessWidget {
  /// Creates a row with [label] and a [control] on the right.
  const new({required this.label, required this.control, super.key});

  /// Row label.
  final String label;

  /// The control.
  final Widget control;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 22, color: Palette.white),
            ),
          ),
          SizedBox(
            width: 300,
            child: Align(alignment: Alignment.centerRight, child: control),
          ),
        ],
      ),
    );
  }
}
