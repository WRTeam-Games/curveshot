import 'dart:async';

import 'package:curveshot/app/theme.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/screens/game_screen.dart';
import 'package:curveshot/ui/screens/leaderboard_screen.dart';
import 'package:curveshot/ui/screens/settings_screen.dart';
import 'package:curveshot/ui/screens/staff_screen.dart';
import 'package:curveshot/ui/screens/title_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root widget: theme, routes and audio start-up.
class CurveShotApp extends ConsumerStatefulWidget {
  /// Creates the app.
  const new({super.key});

  @override
  ConsumerState<CurveShotApp> createState() => _CurveShotAppState();
}

class _CurveShotAppState extends ConsumerState<CurveShotApp> {
  bool _audioStarted = false;

  @override
  void initState() {
    super.initState();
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
