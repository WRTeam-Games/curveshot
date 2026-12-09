import 'dart:async';

import 'package:curveshot/app/theme.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/screens/game_screen.dart';
import 'package:curveshot/ui/screens/leaderboard_screen.dart';
import 'package:curveshot/ui/screens/settings_screen.dart';
import 'package:curveshot/ui/screens/staff_screen.dart';
import 'package:curveshot/ui/screens/title_screen.dart';
import 'package:curveshot/ui/widgets/game_splash.dart';
import 'package:curveshot/wrteam_intro/studio_intro.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root widget: theme, routes and audio start-up.
class CurveShotApp extends ConsumerStatefulWidget {
  /// Creates the app.
  const new({this.splash = true, super.key});

  /// Show the game's splash before the title screen. Tests turn it off.
  final bool splash;

  @override
  ConsumerState<CurveShotApp> createState() => _CurveShotAppState();
}

class _CurveShotAppState extends ConsumerState<CurveShotApp> {
  bool _audioStarted = false;

  /// Hushes the music while the app or browser tab is out of sight.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(audioServiceProvider).setHidden(hidden: true),
      onShow: () => ref.read(audioServiceProvider).setHidden(hidden: false),
    );
    // Browsers only allow audio after a user gesture, so on web the engine
    // starts on the first tap or key press. Elsewhere it starts right away.
    if (kIsWeb) {
      HardwareKeyboard.instance.addHandler(_onKey);
    } else {
      _startAudio();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    _startAudio();
    return false;
  }

  void _startAudio() {
    if (_audioStarted) return;
    _audioStarted = true;
    HardwareKeyboard.instance.removeHandler(_onKey);
    final audio = ref.read(audioServiceProvider);
    unawaited(
      audio.start().then((_) async {
        final settings = await ref.read(settingsProvider.future);
        // The studio intro is silent; music comes in with the game's splash.
        await studioIntroFinished;
        audio
          ..setMusicVolume(settings.musicVolume)
          ..setSfxVolume(settings.sfxVolume)
          ..startMusic();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(onPointerDown: (_) => _startAudio(), child: _buildApp());
  }

  Widget _buildApp() {
    return MaterialApp(
      title: 'CurveShot',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      initialRoute: TitleScreen.routeName,
      builder: (context, child) => widget.splash
          ? GameSplash(child: child ?? const SizedBox.shrink())
          : child ?? const SizedBox.shrink(),
      onGenerateRoute: (settings) {
        final page = switch (settings.name) {
          GameScreen.routeName => const GameScreen(),
          LeaderboardScreen.routeName => const LeaderboardScreen(),
          SettingsScreen.routeName => const SettingsScreen(),
          StaffScreen.routeName => const StaffScreen(),
          _ => const TitleScreen(),
        };
        return PageRouteBuilder<void>(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        );
      },
    );
  }
}
