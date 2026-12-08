import 'dart:math' as math;

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/core/number_format.dart';
import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/ui/widgets/bullet_icon.dart';
import 'package:curveshot/ui/widgets/leaderboard_table.dart';
import 'package:curveshot/ui/widgets/screen_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Today and All-time leaderboards, top 100 each.
///
/// On wide screens: the view switch, a podium for the top three and a few
/// board stats on the left, the full table on the right.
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
    final entries = boardEntries(all, _view);
    final switcher = SegmentedButton<BoardView>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: BoardView.today, label: Text('TODAY')),
        ButtonSegment(value: BoardView.allTime, label: Text('ALL-TIME')),
      ],
      selected: {_view},
      onSelectionChanged: (v) => setState(() => _view = v.first),
    );
    final viewName = _view == BoardView.today ? "TODAY'S" : 'ALL-TIME';

    return ScreenFrame(
      title: 'LEADERBOARD',
      subtitle: 'TOP 100 · SAVED ON THIS DEVICE',
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < wideLayoutBreakpoint) {
            return Column(
              children: [
                switcher,
                const SizedBox(height: 12),
                Expanded(child: LeaderboardTable(entries: entries)),
              ],
            );
          }
          final side = math.min(440, box.maxWidth * 0.34).toDouble();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: side,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: switcher),
                      const SizedBox(height: 20),
                      _Podium(entries: entries),
                      const SizedBox(height: 20),
                      _Stats(entries: entries),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: NeonPanel(
                  title: '$viewName RANKING',
                  icon: Icons.emoji_events_rounded,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                  fill: true,
                  child: LeaderboardTable(entries: entries, detailed: true),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The top three as cards: first place large, then second and third.
class _Podium extends StatelessWidget {
  const new({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    LeaderboardEntry? at(int i) => i < entries.length ? entries[i] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PodiumCard(rank: 1, entry: at(0), big: true),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _PodiumCard(rank: 2, entry: at(1))),
            const SizedBox(width: 12),
            Expanded(child: _PodiumCard(rank: 3, entry: at(2))),
          ],
        ),
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const new({required this.rank, required this.entry, this.big = false});

  final int rank;
  final LeaderboardEntry? entry;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final color = switch (rank) {
      1 => Palette.gold,
      2 => const Color(0xFFCFD6E6),
      _ => Palette.orange,
    };
    final e = entry;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: big ? 20 : 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: e == null ? 0.04 : 0.16),
            Palette.ground.withValues(alpha: 0.9),
          ],
        ),
        border: Border.all(
          color: color.withValues(alpha: e == null ? 0.25 : 0.8),
          width: big ? 2 : 1.5,
        ),
        boxShadow: e == null
            ? null
            : [BoxShadow(color: color.withValues(alpha: 0.12), blurRadius: 14)],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                rank == 1
                    ? Icons.emoji_events_rounded
                    : Icons.military_tech_rounded,
                color: color,
                size: big ? 30 : 22,
              ),
              const SizedBox(width: 6),
              Text(
                switch (rank) {
                  1 => '1ST',
                  2 => '2ND',
                  _ => '3RD',
                },
                style: TextStyle(
                  fontSize: big ? 20 : 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (e != null) ...[
                BulletIcon.forIndex(e.bulletColor, width: big ? 52 : 36),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  e?.name ?? '---',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: big ? 28 : 18,
                    fontWeight: FontWeight.w800,
                    color: e == null ? Palette.muted : Palette.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              e == null ? '0' : groupDigits(e.score),
              style: TextStyle(
                fontSize: big ? 46 : 26,
                fontWeight: FontWeight.w900,
                color: e == null ? Palette.muted : color,
                shadows: e == null ? null : neonShadows(color, strength: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A few numbers about the board being shown.
class _Stats extends StatelessWidget {
  const new({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    var kills = 0;
    var combo = 0;
    var total = 0;
    for (final e in entries) {
      kills += e.badKills;
      combo = math.max(combo, e.bestCombo);
      total += e.score;
    }
    final average = entries.isEmpty ? 0 : (total / entries.length).round();
    Widget stat(String label, String value, Color color) => Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              letterSpacing: 1.5,
              color: Palette.muted,
            ),
          ),
        ],
      ),
    );
    return NeonPanel(
      title: 'BOARD STATS',
      icon: Icons.insights_rounded,
      accent: Palette.magenta,
      child: Column(
        children: [
          Row(
            children: [
              stat('RUNS', groupDigits(entries.length), Palette.white),
              stat('AVG SCORE', groupDigits(average), Palette.cyan),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              stat('BAD GUYS DOWN', groupDigits(kills), Palette.enemy),
              stat('BEST COMBO', 'x${groupDigits(combo)}', Palette.gold),
            ],
          ),
        ],
      ),
    );
  }
}
