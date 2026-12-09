import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// One-shot sound effects. Every file is synthesized by
/// `tool/sound/generate_sounds.py`.
enum Sfx {
  /// Gravity flip whoosh.
  flip('flip'),

  /// Bad guy killed.
  badHit('bad_hit'),

  /// Good guy hit (sad tone).
  goodHit('good_hit'),

  /// Crate broken.
  propWood('prop_wood'),

  /// Glass pane or bottles broken.
  propGlass('prop_glass'),

  /// Barrel broken.
  propMetal('prop_metal'),

  /// Target board hit.
  target('target'),

  /// Shield lost on an obstacle.
  shieldLoss('shield_loss'),

  /// Combo multiplier went up.
  comboStep('combo_step'),

  /// Distance milestone reached.
  milestone('milestone'),

  /// The opening gunshot.
  shot('shot'),

  /// Menu focus or click.
  uiClick('ui_click'),

  /// Menu confirm.
  uiConfirm('ui_confirm');

  new(this.file);

  /// File name without extension in `assets/audio/`.
  final String file;

  /// Asset key for this sound.
  String get asset => 'assets/audio/$file.wav';
}

/// Plays music and sound effects. The game only talks to this interface.
abstract interface class AudioService {
  /// Starts the audio engine and loads sounds. Safe to call more than once.
  /// On web it must run after a user gesture.
  Future<void> start();

  /// Plays a one-shot effect. [pitch] 1 is normal speed.
  void play(Sfx sfx, {double pitch = 1, double volume = 1});

  /// Turns the floor/ceiling scrape loop on or off.
  void setScrape({required bool on});

  /// Starts the looping music track if it isn't playing.
  void startMusic();

  /// Music volume from 0 to 1.
  void setMusicVolume(double value);

  /// Effects volume from 0 to 1.
  void setSfxVolume(double value);

  /// Silences the looping sounds while the app or tab is hidden, and brings
  /// the music back when it returns.
  void setHidden({required bool hidden});

  /// Releases the engine.
  void dispose();
}

/// An [AudioService] that does nothing. Used in tests and as a fallback when
/// the audio engine can't start.
class SilentAudioService implements AudioService {
  /// Creates a silent service.
  const new();

  @override
  Future<void> start() async {}

  @override
  void play(Sfx sfx, {double pitch = 1, double volume = 1}) {}

  @override
  void setScrape({required bool on}) {}

  @override
  void startMusic() {}

  @override
  void setMusicVolume(double value) {}

  @override
  void setSfxVolume(double value) {}

  @override
  void setHidden({required bool hidden}) {}

  @override
  void dispose() {}
}

/// [AudioService] backed by flutter_soloud: low latency on mobile, desktop
/// and web.
class SoloudAudioService implements AudioService {
  /// Creates the service. Nothing happens until [start].
  new();

  static const String _musicAsset = 'assets/audio/music_loop.flac';
  static const String _scrapeAsset = 'assets/audio/scrape_loop.wav';
  static const double _scrapeLevel = 0.35;
  static const Duration _scrapeFade = Duration(milliseconds: 90);

  final SoLoud _soloud = SoLoud.instance;
  final Map<Sfx, AudioSource> _sources = {};
  AudioSource? _music;
  AudioSource? _scrape;
  SoundHandle? _musicHandle;
  SoundHandle? _scrapeHandle;
  bool _scrapeOn = false;
  Future<void>? _starting;
  bool _ready = false;

  double _musicVolume = 0.55;
  double _sfxVolume = 0.9;

  @override
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    try {
      if (!_soloud.isInitialized) await _soloud.init();
      for (final sfx in Sfx.values) {
        _sources[sfx] = await _soloud.loadAsset(sfx.asset);
      }
      _scrape = await _soloud.loadAsset(_scrapeAsset);
      _music = await _soloud.loadAsset(_musicAsset, mode: LoadMode.disk);
      _ready = true;
    } on Object catch (error, stack) {
      // Audio is optional: keep the game running silently.
      debugPrint('Audio failed to start: $error\n$stack');
      _ready = false;
    }
  }

  @override
  void play(Sfx sfx, {double pitch = 1, double volume = 1}) {
    if (!_ready) return;
    final source = _sources[sfx];
    if (source == null) return;
    final handle = _soloud.play(source, volume: volume * _sfxVolume);
    if (pitch != 1) _soloud.setRelativePlaySpeed(handle, pitch);
  }

  @override
  void setScrape({required bool on}) {
    if (!_ready || on == _scrapeOn) return;
    _scrapeOn = on;
    final source = _scrape;
    if (source == null) return;
    var handle = _scrapeHandle;
    if (handle == null || !_soloud.getIsValidVoiceHandle(handle)) {
      handle = _scrapeHandle = _soloud.play(source, volume: 0, looping: true);
    }
    _soloud.fadeVolume(handle, on ? _scrapeLevel * _sfxVolume : 0, _scrapeFade);
  }

  @override
  void startMusic() {
    if (!_ready) return;
    final music = _music;
    if (music == null) return;
    final handle = _musicHandle;
    if (handle != null && _soloud.getIsValidVoiceHandle(handle)) return;
    _musicHandle = _soloud.play(music, volume: _musicVolume, looping: true);
  }

  @override
  void setMusicVolume(double value) {
    _musicVolume = value.clamp(0, 1);
    final handle = _musicHandle;
    if (_ready && handle != null) _soloud.setVolume(handle, _musicVolume);
  }

  @override
  void setSfxVolume(double value) => _sfxVolume = value.clamp(0, 1);

  @override
  void setHidden({required bool hidden}) {
    if (!_ready) return;
    if (hidden) setScrape(on: false);
    final music = _musicHandle;
    if (music != null && _soloud.getIsValidVoiceHandle(music)) {
      _soloud.setPause(music, hidden);
    }
  }

  @override
  void dispose() {
    if (_soloud.isInitialized) _soloud.deinit();
    _ready = false;
    _starting = null;
  }
}

/// The app-wide audio service.
final audioServiceProvider = Provider<AudioService>((ref) {
  final service = SoloudAudioService();
  ref.onDispose(service.dispose);
  return service;
});
