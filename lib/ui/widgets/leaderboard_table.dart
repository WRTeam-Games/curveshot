import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:flutter/material.dart';

/// Which leaderboard view to show.
enum BoardView {
  /// Runs played today.
  today,

  /// Every run.
  allTime,
}

/// Filters [all] (best first) for [view] and caps it at [limit].
List<LeaderboardEntry> boardEntries(
  List<LeaderboardEntry> all,
  BoardView view, {
  int limit = 100,
  DateTime? now,
}) {
  final day = now ?? DateTime.now();
  final list = view == BoardView.today
      ? all.where((e) => e.isSameDay(day))
      : all;
  return list.take(limit).toList();
}

/// A large, high-contrast leaderboard list. [highlightId] marks the newest
/// entry.
class LeaderboardTable extends StatelessWidget {
  /// Creates the table.
  const new({
    required this.entries,
    this.highlightId,
    this.compact = false,
    this.onDelete,
    super.key,
  });

  /// Entries in rank order.
  final List<LeaderboardEntry> entries;

  /// Entry to highlight.
  final String? highlightId;

  /// Smaller rows without dates (title screen).
  final bool compact;

  /// Shows a delete button on each row (staff menu).
  final void Function(LeaderboardEntry)? onDelete;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No runs yet. Be the first!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: compact ? 18 : 22, color: Palette.muted),
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      itemCount: entries.length,
      itemBuilder: (context, i) => _Row(
        rank: i + 1,
        entry: entries[i],
        highlight: entries[i].id == highlightId,
        compact: compact,
        onDelete: onDelete,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const new({
    required this.rank,
    required this.entry,
    required this.highlight,
    required this.compact,
    required this.onDelete,
  });

  final int rank;
  final LeaderboardEntry entry;
  final bool highlight;
  final bool compact;
  final void Function(LeaderboardEntry)? onDelete;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 18.0 : 22.0;
    final color = highlight ? Palette.gold : Palette.white;
    final rankColor = switch (rank) {
      1 => Palette.gold,
      2 => Palette.cyan,
      3 => Palette.magenta,
      _ => Palette.muted,
    };
    final date = entry.playedAt;
    final when =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 6 : 10),
      decoration: BoxDecoration(
        color: highlight
            ? Palette.gold.withValues(alpha: 0.14)
            : Palette.navy.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight ? Palette.gold : Palette.violet,
          width: highlight ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 40 : 56,
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w900,
                color: rankColor,
              ),
            ),
          ),
          Expanded(
            child: Text(
              entry.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: color,
                shadows: highlight
                    ? neonShadows(Palette.gold, strength: 0.4)
                    : null,
              ),
            ),
          ),
          Text(
            '${entry.score}',
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          if (!compact) ...[
            SizedBox(
              width: 110,
              child: Text(
                '${entry.distanceMeters} m',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: size * 0.8, color: Palette.cyan),
              ),
            ),
            SizedBox(
              width: 140,
              child: Text(
                when,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: size * 0.7, color: Palette.muted),
              ),
            ),
          ],
          if (onDelete != null)
            IconButton(
              tooltip: 'Delete ${entry.name}',
              color: Palette.danger,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => onDelete!(entry),
            ),
        ],
      ),
    );
  }
}
