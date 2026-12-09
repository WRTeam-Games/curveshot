import 'dart:async';

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/app/theme.dart';
import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:curveshot/services/fullscreen/fullscreen.dart';
import 'package:curveshot/ui/screens/game_screen.dart';
import 'package:curveshot/ui/screens/leaderboard_screen.dart';
import 'package:curveshot/ui/screens/settings_screen.dart';
import 'package:curveshot/ui/screens/staff_screen.dart';
import 'package:curveshot/ui/widgets/leaderboard_table.dart';
import 'package:curveshot/ui/widgets/neon_button.dart';
import 'package:curveshot/ui/widgets/neon_title.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The attract screen: the game plays itself behind the logo, the best
/// runs of all time invite people to play, and the menu offers Play,
/// Leaderboard and Settings.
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
      unawaited(_go(StaffScreen.routeName));
    }
  }

  /// Opens [route], with the attract game paused while it is covered:
  /// Flame's loop is not stopped by the route below being hidden, so it
  /// would otherwise run a second full sim under every real run.
  Future<void> _go(String route) async {
    _attract.pauseEngine();
    await Navigator.of(context).pushNamed(route);
    if (mounted) _attract.resumeEngine();
  }

  void _play() {
    // On a phone browser, Play doubles as the gesture that allows going
    // full screen and turning to landscape.
    if (Fullscreen.touchBrowser) {
      unawaited(Fullscreen.enter(lockLandscape: true));
    }
    unawaited(_go(GameScreen.routeName));
  }

  @override
  Widget build(BuildContext context) {
    // The attract game was made before settings loaded: keep it in step
    // (reduce motion, graphics quality).
    ref.listen(settingsProvider, (_, next) {
      final s = next.value;
      if (s != null) _attract.settings = s;
    });
    final all = ref.watch(leaderboardProvider).value ?? const [];
    final top = boardEntries(all, BoardView.allTime, limit: 5);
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
          if (Fullscreen.supported)
            const SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: _FullscreenButton(),
                ),
              ),
            ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final menu = FocusTraversalGroup(child: _menu());
                final board = _board(top);
                if (box.maxWidth >= box.maxHeight) {
                  // Landscape: menu and board side by side, scaled down
                  // as one piece on short screens (a phone held sideways).
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [menu, const SizedBox(width: 64), board],
                        ),
                      ),
                    ),
                  );
                }
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [menu, const SizedBox(height: 32), board],
                    ),
                  ),
                );
              },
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
            height: 150,
            semanticLabel: 'CurveShot emblem',
          ),
        ),
        NeonTitle(
          animate: !ref.watch(
            settingsProvider.select((s) => s.value?.reduceMotion ?? false),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'TAP TO FLIP GRAVITY',
            softWrap: false,
            style: TextStyle(
              fontSize: 18,
              letterSpacing: 6,
              color: Palette.cyan,
              shadows: neonShadows(Palette.cyan, strength: 0.4),
            ),
          ),
        ),
        const SizedBox(height: 32),
        NeonButton(
          label: 'Play',
          autofocus: true,
          width: 300,
          pulse: true,
          onPressed: _play,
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

  Widget _board(List<dynamic> entries) {
    return Container(
      width: 420,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.night.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Palette.gold, width: 2),
        boxShadow: [
          BoxShadow(
            color: Palette.gold.withValues(alpha: 0.12),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ALL-TIME TOP 5',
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

/// Toggles browser full screen (web only).
class _FullscreenButton extends StatefulWidget {
  const new();

  @override
  State<_FullscreenButton> createState() => _FullscreenButtonState();
}

class _FullscreenButtonState extends State<_FullscreenButton> {
  Future<void> _toggle() async {
    if (Fullscreen.active) {
      await Fullscreen.exit();
    } else {
      await Fullscreen.enter(lockLandscape: Fullscreen.touchBrowser);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final on = Fullscreen.active;
    return IconButton(
      tooltip: on ? 'Exit full screen' : 'Full screen',
      iconSize: 36,
      color: Palette.cyan,
      icon: Icon(on ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded),
      onPressed: () => unawaited(_toggle()),
    );
  }
}
