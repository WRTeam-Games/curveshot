import 'dart:math' as math;

import 'package:curveshot/core/fixed_step.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/background/background.dart';
import 'package:curveshot/game/bullet/bullet.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/bullet/bullet_trail.dart';
import 'package:curveshot/game/fx/surface_sparks.dart';
import 'package:curveshot/game/run/run_controller.dart';
import 'package:curveshot/game/world/corridor.dart';
import 'package:curveshot/game/world/obstacles/obstacle_layer.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The CurveShot Flame game.
///
/// Runs the [RunController] at a fixed rate, positions the camera and passes
/// input along. All rules live in plain Dart classes; components only draw.
class CurveShotGame extends FlameGame with TapCallbacks, KeyboardEvents {
  /// Creates a game. A random seed is picked when [seed] is null. Sound goes
  /// through [audio]; it defaults to silence (tests).
  new({int? seed, this.audio = const SilentAudioService()})
    : run = RunController(seed: seed ?? _randomSeed()),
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

  int _heardFlips = 0;
  int _heardHits = 0;
  bool _reportedOver = false;
  double _hudTimer = 0;

  /// Name of the overlay shown when the run ends.
  static const String runOverOverlay = 'runOver';

  /// HUD values, refreshed a few times a second rather than every frame.
  final ValueNotifier<HudData> hud = ValueNotifier(
    const HudData(shields: GameTuning.startingShields, meters: 0),
  );

  /// Debug only: draws the generator's safe path. Toggle with G.
  bool showSafePath = false;

  /// State of the current run.
  final RunController run;

  /// Turns frame times into fixed sim steps.
  final FixedStepClock clock = FixedStepClock(hz: GameTuning.simHz);

  /// Interpolation factor between the last two sim states.
  double alpha = 0;

  /// Left edge of the visible world, in world units.
  double viewLeft = 0;

  /// Width of the visible world, in world units.
  double viewWidth = GameTuning.worldHeight * 16 / 9;

  /// Called once per fixed step after the sim advances. Components that need
  /// to sample the sim (trail, sparks) register here.
  final List<void Function(double dt)> stepListeners = [];

  double get _stepDt => clock.step;

  @override
  Color backgroundColor() => const Color(0xFF070418);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = const Anchor(GameTuning.cameraLeadFraction, 0.5)
      ..position = Vector2(0, GameTuning.worldHeight / 2);
    await world.addAll([
      Corridor(),
      ObstacleLayer(),
      BulletTrail(),
      SurfaceSparks(),
      Bullet(),
    ]);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    final aspect = math.min(size.x / size.y, GameTuning.maxAspectRatio);
    final viewportHeight = size.y;
    final viewportWidth = viewportHeight * aspect;
    camera.viewport
      ..size = Vector2(viewportWidth, viewportHeight)
      ..position = Vector2((size.x - viewportWidth) / 2, 0);
    camera.viewfinder.zoom = viewportHeight / GameTuning.worldHeight;
    viewWidth = GameTuning.worldHeight * aspect;
  }

  @override
  void update(double dt) {
    final steps = clock.advance(dt);
    final stepDt = _stepDt;
    for (var i = 0; i < steps; i++) {
      run.step(stepDt);
      for (final listener in stepListeners) {
        listener(stepDt);
      }
    }
    alpha = clock.alpha;

    final camX = run.bullet.renderX(alpha);
    // Viewfinder.position returns a copy; write the transform directly so
    // the camera moves without allocating a vector each frame.
    camera.viewfinder.transform.offset.setValues(
      -camX,
      -GameTuning.worldHeight / 2,
    );
    viewLeft = camX - viewWidth * GameTuning.cameraLeadFraction;

    _updateAudio();
    _updateHud(dt);
    if (run.isOver && !_reportedOver) {
      _reportedOver = true;
      audio.setScrape(on: false);
      overlays.add(runOverOverlay);
    }
    super.update(dt);
  }

  void _updateHud(double dt) {
    _hudTimer -= dt;
    if (_hudTimer > 0 && !run.isOver) return;
    _hudTimer = 0.1;
    final meters = run.bestDistance.floor();
    final current = hud.value;
    if (current.shields != run.shields || current.meters != meters) {
      hud.value = HudData(shields: run.shields, meters: meters);
    }
  }

  void _updateAudio() {
    final bullet = run.bullet;
    if (run.flips != _heardFlips) {
      _heardFlips = run.flips;
      // Slightly higher pitch when flipping up, lower when flipping down.
      audio.play(Sfx.flip, pitch: bullet.gravityDir < 0 ? 1.08 : 0.94);
    }
    if (run.obstacleHits != _heardHits) {
      _heardHits = run.obstacleHits;
      audio.play(Sfx.shieldLoss);
    }
    audio.setScrape(
      on: bullet.contact != SurfaceContact.none && !run.frozen && !run.isOver,
    );
  }

  @override
  void onRemove() {
    audio.setScrape(on: false);
    super.onRemove();
  }

  /// Flips gravity on the next sim step.
  void flip() => run.requestFlip();

  @override
  void onTapDown(TapDownEvent event) => flip();

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (kDebugMode &&
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyG) {
      showSafePath = !showSafePath;
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && _flipKeys.contains(event.logicalKey)) {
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
  const new({required this.shields, required this.meters});

  /// Shields left.
  final int shields;

  /// Distance in whole meters.
  final int meters;
}
