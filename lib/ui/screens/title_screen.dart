import 'dart:async';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/ui/screens/game_screen.dart';
import 'package:curveshot/ui/screens/leaderboard_screen.dart';
import 'package:curveshot/ui/screens/settings_screen.dart';
import 'package:curveshot/ui/screens/staff_screen.dart';
import 'package:curveshot/ui/widgets/leaderboard_table.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The attract screen: the game plays itself behind the logo, today's best
/// runs invite people to play, and the menu offers Play, Leaderboard and
/// Settings.
///
/// Staff menu: hold the logo for 3 seconds, or press Ctrl+Shift+S.
class TitleScreen extends ConsumerStatefulWidget {
  /// Creates the title screen.
  const new({super.key});

  /// Route name.
  static const String routeName = '/';

  @override
  ConsumerState<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends ConsumerState<TitleScreen> {
  late final CurveShotGame _attract = CurveShotGame(
    autopilot: true,
    settings: ref.read(settingsProvider.notifier).current,
  );
  Timer? _staffHold;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _staffHold?.cancel();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final keys = HardwareKeyboard.instance;
    if (event.logicalKey == LogicalKeyboardKey.keyS &&
        keys.isControlPressed &&
        keys.isShiftPressed) {
      _openStaff();
      return true;
    }
    return false;
  }

  void _openStaff() {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pushNamed(StaffScreen.routeName);
    }
  }

  void _go(String route) => Navigator.of(context).pushNamed(route);

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(leaderboardProvider).value ?? const [];
    final today = boardEntries(all, BoardView.today, limit: 5);
    final top = today.isEmpty
        ? boardEntries(all, BoardView.allTime, limit: 5)
        : today;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              // The menu, not the attract game, must own keyboard focus.
              child: ExcludeFocus(
                child: GameWidget(game: _attract, autofocus: false),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Palette.night.withValues(alpha: 0.82),
                    Palette.night.withValues(alpha: 0.45),
                    Palette.night.withValues(alpha: 0.82),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 56,
                  runSpacing: 32,
                  children: [
                    FocusTraversalGroup(child: _menu()),
                    _board(top, isToday: today.isNotEmpty),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapDown: (_) {
            _staffHold?.cancel();
            _staffHold = Timer(const Duration(seconds: 3), _openStaff);
          },
          onTapUp: (_) => _staffHold?.cancel(),
          onTapCancel: () => _staffHold?.cancel(),
          child: Image.asset(
            'assets/branding/logo_foreground.png',
            height: 140,
            semanticLabel: 'CurveShot logo',
          ),
        ),
        Text(
          'CurveShot',
          style: TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            color: Palette.white,
            shadows: neonShadows(Palette.magenta),
          ),
        ),
        Text(
          'TAP TO FLIP GRAVITY',
          style: TextStyle(
            fontSize: 18,
            letterSpacing: 6,
            color: Palette.cyan,
            shadows: neonShadows(Palette.cyan, strength: 0.4),
          ),
        ),
        const SizedBox(height: 32),
        NeonButton(
          label: 'Play',
          autofocus: true,
          width: 300,
          onPressed: () => _go(GameScreen.routeName),
        ),
        const SizedBox(height: 14),
        NeonButton(
          label: 'Leaderboard',
          color: Palette.magenta,
          width: 300,
          onPressed: () => _go(LeaderboardScreen.routeName),
        ),
        const SizedBox(height: 14),
        NeonButton(
          label: 'Settings',
          color: Palette.magenta,
          width: 300,
          onPressed: () => _go(SettingsScreen.routeName),
        ),
      ],
    );
  }

  Widget _board(List<dynamic> entries, {required bool isToday}) {
    return Container(
      width: 420,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.night.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Palette.gold, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isToday ? "TODAY'S TOP 5" : 'TOP 5',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: Palette.gold,
              shadows: neonShadows(Palette.orange, strength: 0.5),
            ),
          ),
          const SizedBox(height: 10),
          LeaderboardTable(entries: entries.cast(), compact: true),
          const SizedBox(height: 10),
          const Text(
            'Can you beat them?',
            style: TextStyle(fontSize: 18, color: Palette.white),
          ),
        ],
      ),
    );
  }
}
