import 'dart:async';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/number_format.dart';
import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/ui/widgets/leaderboard_table.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:curveshot/ui/widgets/screen_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hidden staff menu (hold the title logo for 3 s, or Ctrl+Shift+S):
/// reset today's board, delete one entry, clear everything, and export
/// the board as CSV to the clipboard. Also holds the booth machine's
/// technical options: low graphics quality and the fps overlay.
class StaffScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  /// Route name.
  static const String routeName = '/staff';

  Future<bool> _confirm(BuildContext context, String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.navy,
        title: const Text('Are you sure?'),
        content: Text(message, style: const TextStyle(fontSize: 18)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('YES', style: TextStyle(color: Palette.danger)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _toast(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text, style: const TextStyle(fontSize: 18))),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(leaderboardProvider).value ?? const [];
    final notifier = ref.read(leaderboardProvider.notifier);
    final settings = ref.watch(settingsProvider).value ?? const GameSettings();
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final lowQuality = settings.quality == GraphicsQuality.low;

    Future<void> delete(LeaderboardEntry e) async {
      if (await _confirm(
        context,
        'Delete ${e.name} (${groupDigits(e.score)})?',
      )) {
        await notifier.delete(e.id);
      }
    }

    return ScreenFrame(
      title: 'STAFF',
      child: Column(
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              NeonButton(
                label: 'Reset today',
                color: Palette.gold,
                width: 230,
                onPressed: () async {
                  if (await _confirm(context, "Remove all of today's runs?")) {
                    await notifier.clearToday();
                    if (context.mounted) _toast(context, "Today's board reset");
                  }
                },
              ),
              NeonButton(
                label: 'Export CSV',
                width: 230,
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: leaderboardCsv(all)),
                  );
                  if (context.mounted) {
                    _toast(context, '${all.length} entries copied as CSV');
                  }
                },
              ),
              NeonButton(
                label: 'Clear all',
                color: Palette.danger,
                width: 230,
                onPressed: () async {
                  if (await _confirm(
                    context,
                    'Delete every run ever saved on this device? '
                    'This cannot be undone.',
                  )) {
                    await notifier.clearAll();
                    if (context.mounted) _toast(context, 'Leaderboard cleared');
                  }
                },
              ),
              NeonButton(
                label: lowQuality ? 'Graphics: Low' : 'Graphics: High',
                color: Palette.magenta,
                width: 230,
                onPressed: () => unawaited(
                  settingsNotifier.change(
                    (s) => s.copyWith(
                      quality: lowQuality
                          ? GraphicsQuality.high
                          : GraphicsQuality.low,
                    ),
                  ),
                ),
              ),
              NeonButton(
                label: settings.showFps ? 'FPS: On' : 'FPS: Off',
                color: Palette.magenta,
                width: 230,
                onPressed: () => unawaited(
                  settingsNotifier.change(
                    (s) => s.copyWith(showFps: !s.showFps),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${all.length} entries stored',
            style: const TextStyle(fontSize: 16, color: Palette.muted),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LeaderboardTable(
              entries: all,
              onDelete: (e) => unawaited(delete(e)),
            ),
          ),
        ],
      ),
    );
  }
}
