import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/number_format.dart';
import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/ui/widgets/bullet_icon.dart';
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
    this.detailed = false,
    this.firstRank = 1,
    this.onDelete,
    super.key,
  });

  /// Entries in rank order.
  final List<LeaderboardEntry> entries;

  /// Entry to highlight.
  final String? highlightId;

  /// Smaller rows without dates (title screen).
  final bool compact;

  /// Adds a column header and the bad guys and best combo columns (for
  /// wide screens).
  final bool detailed;

  /// Rank of the first entry (when the top few are shown elsewhere).
  final int firstRank;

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
    final list = ListView.builder(
      shrinkWrap: true,
      itemCount: entries.length,
      itemBuilder: (context, i) => _Row(
        rank: firstRank + i,
        entry: entries[i],
        highlight: entries[i].id == highlightId,
        compact: compact,
        detailed: detailed,
        onDelete: onDelete,
      ),
    );
    if (!detailed) return list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Header(),
        Flexible(child: list),
      ],
    );
  }
}

const double _rankWidth = 64;
const double _statWidth = 130;
const double _whenWidth = 150;

const TextStyle _headStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w800,
  letterSpacing: 2,
  color: Palette.muted,
);

class _Header extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    Widget cell(String t, double w, {TextAlign align = TextAlign.right}) =>
        SizedBox(
          width: w,
          child: Text(t, textAlign: align, style: _headStyle),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          cell('RANK', _rankWidth, align: TextAlign.left),
          const Expanded(child: Text('NAME', style: _headStyle)),
          cell('BAD GUYS', _statWidth),
          cell('COMBO', _statWidth),
          cell('SCORE', _statWidth + 20),
          cell('WHEN', _whenWidth),
        ],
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
    required this.detailed,
    required this.onDelete,
  });

  final int rank;
  final LeaderboardEntry entry;
  final bool highlight;
  final bool compact;
  final bool detailed;
  final void Function(LeaderboardEntry)? onDelete;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 18.0 : 22.0;
    final color = highlight ? Palette.gold : Palette.white;
    final medal = switch (rank) {
      1 => Palette.gold,
      2 => const Color(0xFFCFD6E6),
      3 => Palette.orange,
      _ => null,
    };
    final date = entry.playedAt;
    final when =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
    final rankCell = medal == null
        ? Text(
            '$rank',
            style: TextStyle(
              fontSize: size * 0.9,
              fontWeight: FontWeight.w900,
              color: Palette.muted,
            ),
          )
        : Container(
            width: size * 1.6,
            height: size * 1.6,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: medal.withValues(alpha: 0.18),
              border: Border.all(color: medal, width: 2),
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: size * 0.75,
                fontWeight: FontWeight.w900,
                color: medal,
              ),
            ),
          );
    Widget stat(String t, double w) => SizedBox(
      width: w,
      child: Text(
        t,
        textAlign: TextAlign.right,
        style: TextStyle(fontSize: size * 0.8, color: Palette.white),
      ),
    );
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 6 : 10),
      decoration: BoxDecoration(
        color: highlight
            ? Palette.gold.withValues(alpha: 0.14)
            : (rank.isOdd ? Palette.steel : Palette.ground).withValues(
                alpha: 0.8,
              ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight
              ? Palette.gold
              : (medal ?? Palette.rim).withValues(
                  alpha: medal == null ? 0.18 : 0.5,
                ),
          width: highlight ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 44 : _rankWidth,
            child: Align(alignment: Alignment.centerLeft, child: rankCell),
          ),
          // The bullet colour this run was played with.
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Semantics(
              label: '${_colorName(entry.bulletColor)} bullet',
              child: BulletIcon.forIndex(entry.bulletColor, width: size * 1.9),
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
          if (detailed) ...[
            stat(groupDigits(entry.badKills), _statWidth),
            stat('x${groupDigits(entry.bestCombo)}', _statWidth),
          ],
          SizedBox(
            width: detailed ? _statWidth + 20 : null,
            child: Text(
              groupDigits(entry.score),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: medal ?? color,
              ),
            ),
          ),
          if (!compact)
            SizedBox(
              width: detailed ? _whenWidth : 140,
              child: Text(
                when,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: size * 0.7, color: Palette.muted),
              ),
            ),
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

String _colorName(int index) =>
    Palette.bulletColorNames[index.clamp(
      0,
      Palette.bulletColorNames.length - 1,
    )];
