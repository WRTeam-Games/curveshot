import 'dart:math' as math;

import 'package:curveshot/app/palette.dart';
import 'package:curveshot/core/fixed_step.dart';
import 'package:curveshot/core/math/easing.dart';
import 'package:curveshot/core/number_format.dart';
import 'package:curveshot/core/play_band.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:curveshot/game/background/background.dart';
import 'package:curveshot/game/bullet/bullet.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/bullet/bullet_trail.dart';
import 'package:curveshot/game/fx/effects.dart';
import 'package:curveshot/game/fx/screen_flash.dart';
import 'package:curveshot/game/fx/surface_sparks.dart';
import 'package:curveshot/game/run/run_controller.dart';
import 'package:curveshot/game/run/run_events.dart';
import 'package:curveshot/game/world/actors/actor.dart';
import 'package:curveshot/game/world/actors/actor_layer.dart';
import 'package:curveshot/game/world/corridor.dart';
import 'package:curveshot/game/world/obstacles/obstacle_layer.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:curveshot/services/haptics_service.dart';
import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The CurveShot Flame game.
///
/// Runs the [RunController] at a fixed rate, positions the camera, passes
/// input along and turns run events into effects and sound. All rules live
/// in plain Dart classes; components only draw.
class CurveShotGame extends FlameGame with TapCallbacks, KeyboardEvents {
  /// Creates a game. A random seed is picked when [seed] is null. With
  /// [autopilot] the game plays itself along the safe path (title screen).
  new({
    int? seed,
    this.audio = const SilentAudioService(),
    this.haptics = const HapticsService(),
    this.autopilot = false,
    this._settings = const GameSettings(),
  }) : run = RunController(seed: seed ?? _randomSeed()),
       super(
         camera: CameraComponent(
           viewport: FixedSizeViewport(1, 1),
           backdrop: Background(),
         ),
       );

  static int _randomSeed() =>
      DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF;

  /// Sound output.
  final AudioService audio;

  /// Vibration output.
  final HapticsService haptics;

  /// Plays itself (attract mode). No input, no sound effects.
  final bool autopilot;

  /// State of the current run.
  RunController run;

  /// Name of the overlay shown when the run ends.
  static const String runOverOverlay = 'runOver';

  /// Name of the pause overlay.
  static const String pauseOverlay = 'pause';

  /// Called once when the run ends.
  VoidCallback? onRunOver;

  /// HUD values, refreshed a few times a second rather than every frame.
  final ValueNotifier<HudData> hud = ValueNotifier(const HudData());

  /// True once the run has ended. Drives hiding the HUD.
  final ValueNotifier<bool> runOver = ValueNotifier(false);

  /// True while the pause menu is up, so the HUD can step aside for it.
  final ValueNotifier<bool> pausedMenu = ValueNotifier(false);

  /// Debug overlay values, refreshed a few times a second.
  final ValueNotifier<DebugStats> debugStats = ValueNotifier(
    const DebugStats(),
  );

  /// Debug only: draws the generator's safe path. Toggle with G.
  bool showSafePath = false;

  /// Turns frame times into fixed sim steps.
  final FixedStepClock clock = FixedStepClock(hz: GameTuning.simHz);

  /// Interpolation factor between the last two sim states.
  double alpha = 0;

  final FrameSmoother _frames = FrameSmoother();

  /// Left edge of the visible world, in world units.
  double viewLeft = 0;

  /// Width of the visible world, in world units.
  double viewWidth = GameTuning.worldHeight * 16 / 9;

  /// Called once per fixed step after the sim advances. Components that need
  /// to sample the sim (trail, sparks) register here.
  final List<void Function(double dt)> stepListeners = [];

  GameSettings _settings;
  final Effects _effects = Effects();
  final ScreenFlash _flash = ScreenFlash();
  final BulletTrail _trail = BulletTrail();

  int _autoPressed = -1;
  final Set<int> _autoFlips = {};
  bool _reportedOver = false;

  /// Counts down to showing the game-over screen; negative when not due.
  double _overIn = -1;
  double _hudTimer = 0;
  double _debugTimer = 0;
  double _fps = 60;
  double _trauma = 0;
  double _shakeTime = 0;
  bool _paused = false;

  /// Held by an overlay (tutorial, bullet picker): stopped, and Esc / P
  /// must not resume it behind that overlay.
  bool _held = false;
  bool _launched = false;

  /// Current settings.
  GameSettings get settings => _settings;

  set settings(GameSettings value) {
    _settings = value;
    audio
      ..setMusicVolume(value.musicVolume)
      ..setSfxVolume(value.sfxVolume);
  }

  /// The bullet's neon colour (casing rim, glow and trail head).
  Color get bulletColor =>
      Palette.bulletColors[_settings.bulletColor.clamp(
        0,
        Palette.bulletColors.length - 1,
      )];

  /// The trail's tail colour: pink, or ice blue for a pink bullet, so the
  /// ribbon always fades through both theme colours.
  Color get trailTailColor =>
      bulletColor == Palette.magenta ? Palette.cyan : Palette.magenta;

  /// True on High graphics quality, unless the device couldn't keep up.
  bool get highQuality =>
      !_autoLow && _settings.quality == GraphicsQuality.high;

  /// Dropped to Low graphics for this game after a long run of slow
  /// frames: the glows are the costliest drawing, and a smooth game beats
  /// a pretty, stuttering one.
  bool _autoLow = false;
  double _slowFor = 0;

  /// True while paused or held.
  bool get isPaused => _paused;

  @override
  Color backgroundColor() => Palette.night;

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = const Anchor(GameTuning.cameraLeadFraction, 0.5);
    await world.addAll([
      Corridor(),
      ObstacleLayer(),
      ActorLayer(),
      _trail,
      SurfaceSparks(),
      _effects,
      Bullet(),
    ]);
    await camera.viewport.add(_flash);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    final band = PlayBand.fit(size.x, size.y);
    camera.viewport
      ..size = Vector2(band.width, band.height)
      ..position = Vector2(band.left, band.top);
    camera.viewfinder.zoom = band.height / GameTuning.worldHeight;
    viewWidth = band.worldWidth;
  }

  /// Starts a fresh run (attract mode uses this to loop).
  void restart({int? seed}) {
    run = RunController(seed: seed ?? _randomSeed());
    _autoFlips.clear();
    _autoPressed = -1;
    _reportedOver = false;
    _overIn = -1;
    runOver.value = false;
    _launched = false;
    _trauma = 0;
    clock.reset();
    _frames.reset();
    _trail.reset();
    _effects.clear();
    overlays.remove(runOverOverlay);
    hud.value = const HudData();
  }

  /// Pauses the sim and shows the pause overlay.
  void pause() {
    if (_paused || _held || run.isOver || autopilot) return;
    _paused = true;
    audio.setScrape(on: false);
    overlays.add(pauseOverlay);
    pausedMenu.value = true;
  }

  /// Resumes after [pause].
  void resume() {
    if (!_paused) return;
    _paused = false;
    clock.reset();
    _frames.reset();
    overlays.remove(pauseOverlay);
    pausedMenu.value = false;
  }

  /// Holds the sim without showing the pause overlay (tutorial).
  void hold({required bool on}) {
    _held = on;
    _paused = on;
    if (!on) clock.reset();
  }

  /// Ends the run by choice.
  void endRun() {
    resume();
    run.quit();
  }

  @override
  void update(double dt) {
    if (dt > 0) _fps = lerpDouble(_fps, 1 / dt, 0.05);
    _watchFrameRate(dt);
    final frame = _frames.smooth(dt);
    if (!_paused) _simulate(frame);
    if (_overIn >= 0) {
      _overIn -= dt;
      if (_overIn < 0) _showRunOver();
    }
    _updateCamera(frame);
    _updateHud(frame);
    _updateDebug(dt);
    super.update(_paused ? 0 : frame);
  }

  void _simulate(double dt) {
    final steps = clock.advance(dt);
    final stepDt = clock.step;
    for (var i = 0; i < steps; i++) {
      if (autopilot) _autopilotInput();
      run.step(stepDt);
      for (final listener in stepListeners) {
        listener(stepDt);
      }
    }
    alpha = clock.alpha;
    if (!_launched && run.steps > 0) {
      _launched = true;
      _launch();
    }
    _handleEvents();

    final bullet = run.bullet;
    if (!autopilot) {
      audio.setScrape(
        on: bullet.contact != SurfaceContact.none && !run.frozen && !run.isOver,
      );
    }
    if (run.isOver && !_reportedOver) {
      _reportedOver = true;
      audio.setScrape(on: false);
      if (autopilot) {
        restart();
      } else if (run.end == RunEnd.quit) {
        _showRunOver();
      } else {
        _overIn = GameTuning.runOverDelay;
      }
    }
    // Attract mode loops after a while so the title stays lively.
    if (autopilot && run.distanceMeters > 900) restart();
  }

  void _watchFrameRate(double dt) {
    if (_autoLow || _paused || dt <= 0 || dt > 0.25) return;
    _slowFor = _fps < GameTuning.autoLowFps ? _slowFor + dt : 0;
    if (_slowFor > GameTuning.autoLowAfter) _autoLow = true;
  }

  void _showRunOver() {
    _overIn = -1;
    overlays.add(runOverOverlay);
    runOver.value = true;
    onRunOver?.call();
  }

  void _autopilotInput() {
    for (final chunk in run.level.chunks) {
      if (chunk.flipSteps.isEmpty || chunk.flipSteps.last < run.steps) {
        continue;
      }
      _autoFlips.addAll(chunk.flipSteps);
    }
    if (_autoFlips.contains(run.steps) && _autoPressed != run.steps) {
      _autoPressed = run.steps;
      run.requestFlip();
    }
  }

  void _handleEvents() {
    final events = run.events;
    final hq = highQuality;
    for (var i = 0; i < events.length; i++) {
      final e = events[i];
      switch (e.type) {
        case RunEventType.flip:
          _effects.ring(e.x, e.y, bulletColor, radius: 60, life: 0.28);
          _sfx(Sfx.flip, pitch: e.value < 0 ? 1.08 : 0.94);
        case RunEventType.badKill:
          _effects
            ..ragdoll(
              e.x,
              e.y,
              Palette.enemy,
              ceiling: e.onCeiling,
              pushX: run.bullet.vx,
            )
            ..ring(e.x, e.y, Palette.enemy, life: 0.3)
            ..burst(e.x, e.y, Palette.gold, count: hq ? 14 : 6)
            ..popup(e.x, e.y - 50, '+${groupDigits(e.value)}', bad: false);
          _addTrauma(0.25);
          _sfx(Sfx.badHit);
          if (!autopilot) haptics.light(enabled: _settings.haptics);
        case RunEventType.goodHit:
          _effects
            ..ragdoll(
              e.x,
              e.y,
              Palette.friend,
              ceiling: e.onCeiling,
              pushX: run.bullet.vx,
            )
            ..ring(e.x, e.y, Palette.danger, radius: 90, life: 0.4)
            ..popup(e.x, e.y - 50, groupDigits(e.value), bad: true);
          _flash.damage(0.35);
          _addTrauma(0.2);
          _sfx(Sfx.goodHit);
        case RunEventType.propBreak:
          _breakProp(ActorKind.values[e.actorKind], e.x, e.y);
          _effects.popup(e.x, e.y - 40, '+${groupDigits(e.value)}', bad: false);
          _addTrauma(0.12);
          if (!autopilot) haptics.light(enabled: _settings.haptics);
        case RunEventType.shieldPickup:
          _effects
            ..ring(e.x, e.y, Palette.cyan, radius: 130, life: 0.5)
            ..ring(e.x, e.y, Palette.white, life: 0.3)
            ..burst(e.x, e.y, Palette.cyan, count: hq ? 18 : 10)
            ..popup(
              e.x,
              e.y - 50,
              e.value > 0 ? '+${groupDigits(e.value)}' : '+SHIELD',
              bad: false,
            );
          _addTrauma(0.12);
          _sfx(Sfx.milestone, pitch: 1.25);
          if (!autopilot) haptics.light(enabled: _settings.haptics);
        case RunEventType.obstacleHit:
          _effects
            ..sparks(e.x, e.y, Palette.hazard, count: hq ? 26 : 12)
            ..ring(e.x, e.y, Palette.hazard, radius: 110)
            ..burst(e.x, e.y, Palette.white, count: 14);
          _flash.damage(0.85);
          _addTrauma(0.7);
          _sfx(Sfx.shieldLoss);
          if (!autopilot) haptics.heavy(enabled: _settings.haptics);
        case RunEventType.comboUp:
          _effects.popup(e.x, e.y - 90, 'x${groupDigits(e.value)}', bad: false);
          _sfx(
            Sfx.comboStep,
            pitch:
                1 + (math.min(e.value, GameTuning.comboPitchSteps) - 2) * 0.06,
          );
        case RunEventType.nearMiss:
          _effects.popup(
            e.x,
            e.y - 46,
            'CLOSE +${groupDigits(e.value)}',
            bad: false,
          );
          _sfx(Sfx.uiClick, pitch: 1.6);
        case RunEventType.milestone:
          _flash.milestone();
          _effects.ring(e.x, e.y, Palette.gold, radius: 260, life: 0.6);
          _sfx(Sfx.milestone);
      }
    }
    events.clear();
  }

  /// The opening shot: muzzle flash, a kick and a burst of sparks.
  void _launch() {
    final b = run.bullet;
    _effects
      ..ring(b.x - 30, b.y, Palette.gold, radius: 120, life: 0.45)
      ..ring(b.x - 30, b.y, Palette.white, life: 0.3)
      ..burst(b.x - 30, b.y, Palette.orange, count: 30, speed: 520);
    _flash.milestone();
    _addTrauma(0.45);
    _sfx(Sfx.shot);
  }

  void _breakProp(ActorKind kind, double x, double y) {
    final push = run.bullet.vx * 0.8;
    switch (kind) {
      case ActorKind.crate:
        _effects.shatter(x, y, const Color(0xFFFFA54A), count: 18, pushX: push);
        _sfx(Sfx.propWood);
      case ActorKind.barrel:
        _effects
          ..shatter(x, y, Palette.gold, count: 14, size: 10, pushX: push)
          ..burst(x, y, Palette.orange, count: 14);
        _sfx(Sfx.propMetal);
      case ActorKind.glass:
        _effects.glassBreak(x, y, pushX: push);
        _addTrauma(0.1);
        _sfx(Sfx.propGlass);
      case ActorKind.bottles:
        _effects.shatter(
          x,
          y,
          const Color(0xFF6BFFB0),
          count: 20,
          size: 6,
          pushX: push,
        );
        _sfx(Sfx.propGlass, pitch: 1.2);
      case ActorKind.target:
        _effects
          ..ring(x, y, Palette.target, radius: 90, life: 0.4)
          ..ring(x, y, Palette.white, radius: 60, life: 0.3)
          ..burst(x, y, Palette.target, count: 16);
        _sfx(Sfx.target);
      case ActorKind.badGuy || ActorKind.goodGuy || ActorKind.shield:
        break;
    }
  }

  void _sfx(Sfx sfx, {double pitch = 1}) {
    if (!autopilot) audio.play(sfx, pitch: pitch);
  }

  void _addTrauma(double amount) {
    if (_settings.reduceMotion) return;
    _trauma = math.min(1, _trauma + amount);
  }

  void _updateCamera(double dt) {
    final camX = run.bullet.renderX(alpha);
    var offX = 0.0;
    var offY = 0.0;
    if (!_settings.reduceMotion) {
      _shakeTime += dt;
      _trauma = math.max(0, _trauma - dt * 1.8);
      final shake = _trauma * _trauma * 16;
      offX = math.sin(_shakeTime * 53) * shake;
      offY = math.cos(_shakeTime * 41) * shake;
    }
    // Snap the camera to whole device pixels so thin neon lines stay sharp
    // while the world scrolls fast, instead of smearing across two pixels
    // and shimmering from frame to frame.
    final views = PlatformDispatcher.instance.views;
    final dpr = views.isEmpty ? 1.0 : views.first.devicePixelRatio;
    final px = camera.viewfinder.zoom * dpr;
    final x = ((camX + offX) * px).roundToDouble() / px;
    final y = ((GameTuning.worldHeight / 2 + offY) * px).roundToDouble() / px;
    // Viewfinder.position returns a copy; write the transform directly so
    // the camera moves without allocating a vector each frame.
    camera.viewfinder.transform.offset.setValues(-x, -y);
    viewLeft = camX - viewWidth * GameTuning.cameraLeadFraction;
  }

  void _updateHud(double dt) {
    _hudTimer -= dt;
    if (_hudTimer > 0 && !run.isOver) return;
    _hudTimer = 0.05;
    final s = run.scoring;
    final next = HudData(
      shields: run.shields,
      meters: run.bestDistance.floor(),
      score: s.score,
      combo: s.combo,
    );
    if (next != hud.value) hud.value = next;
  }

  void _updateDebug(double dt) {
    if (!_settings.showFps) return;
    _debugTimer -= dt;
    if (_debugTimer > 0) return;
    _debugTimer = 0.25;
    final level = run.level;
    var obstacles = 0;
    var actors = 0;
    for (final c in level.chunks) {
      obstacles += c.obstacles.length;
      actors += c.actors.length;
    }
    debugStats.value = DebugStats(
      fps: _fps.round(),
      chunks: level.chunks.length,
      obstacles: obstacles,
      actors: actors,
      obstaclePool: level.obstaclePool.createdCount,
      actorPool: level.actorPool.createdCount,
      speed: run.speed.round(),
      clearance: level.chunks.isEmpty
          ? 0
          : level.chunks.first.clearance.round(),
    );
  }

  @override
  void onRemove() {
    audio.setScrape(on: false);
    super.onRemove();
  }

  /// Flips gravity on the next sim step.
  void flip() {
    if (autopilot || _paused) return;
    run.requestFlip();
  }

  @override
  void onTapDown(TapDownEvent event) => flip();

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is! KeyDownEvent || run.isOver || _held) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (kDebugMode && key == LogicalKeyboardKey.keyG) {
      showSafePath = !showSafePath;
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.keyP ||
        key == LogicalKeyboardKey.gameButtonStart) {
      _paused ? resume() : pause();
      return KeyEventResult.handled;
    }
    if (_flipKeys.contains(key)) {
      flip();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  static final Set<LogicalKeyboardKey> _flipKeys = {
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.gameButtonA,
  };
}

/// Values shown on the HUD.
@immutable
class HudData {
  /// Creates HUD values.
  const new({
    this.shields = GameTuning.startingShields,
    this.meters = 0,
    this.score = 0,
    this.combo = 1,
  });

  /// Shields left.
  final int shields;

  /// Distance in whole meters.
  final int meters;

  /// Current score.
  final int score;

  /// Combo multiplier. The combo ring reads the time left live from the
  /// game, so it is not here: that would rebuild the HUD many times a
  /// second.
  final int combo;

  @override
  bool operator ==(Object other) =>
      other is HudData &&
      other.shields == shields &&
      other.meters == meters &&
      other.score == score &&
      other.combo == combo;

  @override
  int get hashCode => Object.hash(shields, meters, score, combo);
}

/// Values for the debug overlay.
@immutable
class DebugStats {
  /// Creates debug values.
  const new({
    this.fps = 0,
    this.chunks = 0,
    this.obstacles = 0,
    this.actors = 0,
    this.obstaclePool = 0,
    this.actorPool = 0,
    this.speed = 0,
    this.clearance = 0,
  });

  /// Smoothed frames per second.
  final int fps;

  /// Live chunks.
  final int chunks;

  /// Live obstacles.
  final int obstacles;

  /// Live actors.
  final int actors;

  /// Obstacles ever created by the pool.
  final int obstaclePool;

  /// Actors ever created by the pool.
  final int actorPool;

  /// Current speed in units/s.
  final int speed;

  /// Current clearance.
  final int clearance;
}
