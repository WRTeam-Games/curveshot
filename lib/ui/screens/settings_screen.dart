import 'package:curveshot/app/palette.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/ui/widgets/neon_toggle.dart';
import 'package:curveshot/ui/widgets/screen_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Music and effects volume, haptics, graphics quality, reduce motion and
/// the debug overlay.
///
/// On wide screens the settings sit in three panels side by side (Sound,
/// Display, Gameplay) with the controls guide underneath.
class SettingsScreen extends ConsumerWidget {
  /// Creates the screen.
  const new({super.key});

  /// Route name.
  static const String routeName = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value ?? const GameSettings();
    final notifier = ref.read(settingsProvider.notifier);
    final audio = ref.read(audioServiceProvider);
    void set(GameSettings Function(GameSettings) edit) => notifier.change(edit);

    Widget percent(double v) => Text(
      '${(v * 100).round()}%',
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w900,
        color: Palette.cyan,
      ),
    );

    final sound = NeonPanel(
      title: 'SOUND',
      icon: Icons.graphic_eq_rounded,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SettingRow(
            label: 'Music',
            hint: 'Background synth track',
            stacked: true,
            trailing: percent(s.musicVolume),
            control: Slider(
              value: s.musicVolume,
              onChanged: (v) {
                audio.setMusicVolume(v);
                set((s) => s.copyWith(musicVolume: v));
              },
            ),
          ),
          SettingRow(
            label: 'Effects',
            hint: 'Shots, hits and menu clicks',
            stacked: true,
            trailing: percent(s.sfxVolume),
            control: Slider(
              value: s.sfxVolume,
              onChanged: (v) {
                audio.setSfxVolume(v);
                set((s) => s.copyWith(sfxVolume: v));
              },
              onChangeEnd: (_) => audio.play(Sfx.uiClick),
            ),
          ),
        ],
      ),
    );

    final display = NeonPanel(
      title: 'DISPLAY',
      icon: Icons.tv_rounded,
      accent: Palette.magenta,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SettingRow(
            label: 'Graphics',
            hint: 'Use Low on slow machines',
            stacked: true,
            control: Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<GraphicsQuality>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: GraphicsQuality.high,
                    label: Text('HIGH'),
                  ),
                  ButtonSegment(value: GraphicsQuality.low, label: Text('LOW')),
                ],
                selected: {s.quality},
                onSelectionChanged: (v) =>
                    set((s) => s.copyWith(quality: v.first)),
              ),
            ),
          ),
          SettingRow(
            label: 'Reduce motion',
            hint: 'Less shake and flashing',
            control: Switch(
              value: s.reduceMotion,
              onChanged: (v) => set((s) => s.copyWith(reduceMotion: v)),
            ),
          ),
          SettingRow(
            label: 'Show FPS',
            hint: 'Debug overlay',
            control: Switch(
              value: s.showFps,
              onChanged: (v) => set((s) => s.copyWith(showFps: v)),
            ),
          ),
        ],
      ),
    );

    final gameplay = NeonPanel(
      title: 'GAMEPLAY',
      icon: Icons.sports_esports_rounded,
      accent: Palette.gold,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SettingRow(
            label: 'Vibration',
            hint: 'On phones that support it',
            control: Switch(
              value: s.haptics,
              onChanged: (v) => set((s) => s.copyWith(haptics: v)),
            ),
          ),
          SettingRow(
            label: 'Tutorial',
            hint: s.tutorialSeen
                ? 'Show the how-to screen again'
                : 'Shows before the next run',
            control: OutlinedButton(
              onPressed: s.tutorialSeen
                  ? () => set((s) => s.copyWith(tutorialSeen: false))
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.gold,
                side: BorderSide(
                  color: Palette.gold.withValues(
                    alpha: s.tutorialSeen ? 0.8 : 0.25,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              child: Text(
                s.tutorialSeen ? 'RESET' : 'READY',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return ScreenFrame(
      title: 'SETTINGS',
      subtitle: 'SAVED AUTOMATICALLY',
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < wideLayoutBreakpoint) {
            return ListView(
              children: [
                sound,
                const SizedBox(height: 16),
                display,
                const SizedBox(height: 16),
                gameplay,
                const SizedBox(height: 16),
                const _ControlsGuide(),
              ],
            );
          }
          return SingleChildScrollView(
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: sound),
                      const SizedBox(width: 20),
                      Expanded(child: display),
                      const SizedBox(width: 20),
                      Expanded(child: gameplay),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _ControlsGuide(),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Every input, so booth staff and players can check at a glance.
class _ControlsGuide extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String action, String keys) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Palette.cyan, size: 26),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                action,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Palette.white,
                ),
              ),
              Text(
                keys,
                style: const TextStyle(fontSize: 15, color: Palette.muted),
              ),
            ],
          ),
        ],
      ),
    );
    return NeonPanel(
      title: 'CONTROLS',
      icon: Icons.keyboard_rounded,
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        runSpacing: 8,
        children: [
          item(
            Icons.swap_vert_rounded,
            'FLIP GRAVITY',
            'Tap · Click · Space · W · ↑ · Pad A',
          ),
          item(Icons.pause_rounded, 'PAUSE', 'Esc · P · Pad Start'),
          item(Icons.menu_rounded, 'MENUS', 'Tab / arrows + Enter · Gamepad'),
        ],
      ),
    );
  }
}
