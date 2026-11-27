import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/ui/widgets/leaderboard_table.dart';
import 'package:curveshot/ui/widgets/screen_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Today and All-time leaderboards, top 100 each.
class LeaderboardScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({super.key});

  /// Route name.
  static const String routeName = '/leaderboard';

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  BoardView _view = BoardView.today;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(leaderboardProvider).value ?? const [];
    return ScreenFrame(
      title: 'LEADERBOARD',
      child: Column(
        children: [
          SegmentedButton<BoardView>(
            segments: const [
              ButtonSegment(value: BoardView.today, label: Text('TODAY')),
              ButtonSegment(value: BoardView.allTime, label: Text('ALL-TIME')),
            ],
            selected: {_view},
            onSelectionChanged: (v) => setState(() => _view = v.first),
          ),
          const SizedBox(height: 12),
          Expanded(child: LeaderboardTable(entries: boardEntries(all, _view))),
        ],
      ),
    );
  }
}
