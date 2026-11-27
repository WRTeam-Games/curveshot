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

    return ScreenFrame(
      title: 'SETTINGS',
      child: ListView(
        children: [
          SettingRow(
            label: 'Music volume',
            control: Slider(
              value: s.musicVolume,
              onChanged: (v) {
                audio.setMusicVolume(v);
                set((s) => s.copyWith(musicVolume: v));
              },
            ),
          ),
          SettingRow(
            label: 'Effects volume',
            control: Slider(
              value: s.sfxVolume,
              onChanged: (v) {
                audio.setSfxVolume(v);
                set((s) => s.copyWith(sfxVolume: v));
              },
              onChangeEnd: (_) => audio.play(Sfx.uiClick),
            ),
          ),
          SettingRow(
            label: 'Vibration (phones)',
            control: Switch(
              value: s.haptics,
              onChanged: (v) => set((s) => s.copyWith(haptics: v)),
            ),
          ),
          SettingRow(
            label: 'Graphics quality',
            control: SegmentedButton<GraphicsQuality>(
              segments: const [
                ButtonSegment(value: GraphicsQuality.high, label: Text('HIGH')),
                ButtonSegment(value: GraphicsQuality.low, label: Text('LOW')),
              ],
              selected: {s.quality},
              onSelectionChanged: (v) =>
                  set((s) => s.copyWith(quality: v.first)),
            ),
          ),
          SettingRow(
            label: 'Reduce motion',
            control: Switch(
              value: s.reduceMotion,
              onChanged: (v) => set((s) => s.copyWith(reduceMotion: v)),
            ),
          ),
          SettingRow(
            label: 'Show FPS (debug)',
            control: Switch(
              value: s.showFps,
              onChanged: (v) => set((s) => s.copyWith(showFps: v)),
            ),
          ),
          SettingRow(
            label: 'Show the tutorial again',
            control: TextButton(
              onPressed: s.tutorialSeen
                  ? () => set((s) => s.copyWith(tutorialSeen: false))
                  : null,
              child: Text(
                s.tutorialSeen ? 'RESET' : 'WILL SHOW',
                style: const TextStyle(fontSize: 18, color: Palette.cyan),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
