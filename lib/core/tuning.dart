/// Every gameplay number lives here.
///
/// Components and logic read from [GameTuning]; nothing gameplay-related is
/// hardcoded anywhere else. Values are starting points meant to be tuned by
/// playing.
abstract final class GameTuning {
  // ---------------------------------------------------------------------------
  // Simulation
  // ---------------------------------------------------------------------------

  /// Fixed simulation rate in steps per second.
  static const double simHz = 120;

  /// Longest frame time fed into the accumulator, in seconds. Longer frames
  /// (tab switches, debugger pauses) are clamped so the sim never spirals.
  static const double maxFrameTime = 0.25;

  /// Maximum number of fixed steps run in a single frame.
  static const int maxStepsPerFrame = 12;

  // ---------------------------------------------------------------------------
  // World
  // ---------------------------------------------------------------------------

  /// Height of the play area in world units. The camera always shows exactly
  /// this height.
  static const double worldHeight = 720;

  /// Widest aspect ratio the camera shows. Wider screens are letterboxed so
  /// ultrawide players don't see further ahead.
  static const double maxAspectRatio = 21 / 9;

  /// Thickness of the solid floor and ceiling bands, in world units.
  static const double surfaceThickness = 44;

  /// World y of the ceiling surface (the bottom edge of the ceiling band).
  static const double ceilingY = surfaceThickness;

  /// World y of the floor surface (the top edge of the floor band).
  static const double floorY = worldHeight - surfaceThickness;

  /// World units per meter, used for distance and scoring.
  static const double unitsPerMeter = 100;

  // ---------------------------------------------------------------------------
  // Bullet
  // ---------------------------------------------------------------------------

  /// Gravity acceleration in units/s². Tuned so the bullet crosses half the
  /// screen from rest in about 0.45 s.
  static const double gravity = 3550;

  /// Vertical speed cap in units/s. Keeps the curves controllable.
  static const double maxFallSpeed = 1100;

  /// Run speed at the start of a run, in units/s. Crosses a 16:9 screen
  /// (1280 units wide) in about 3.5 s.
  static const double startSpeed = 366;

  /// Speed cap as a multiple of [startSpeed].
  static const double maxSpeedFactor = 1.9;

  /// Speed cap in units/s.
  static const double maxSpeed = startSpeed * maxSpeedFactor;

  /// Capsule radius (half thickness) of the bullet, in world units.
  static const double bulletRadius = 10;

  /// Half the length of the capsule's core segment, in world units.
  static const double bulletHalfLength = 16;

  /// How fast the nose turns toward the velocity direction, per second.
  /// Higher is snappier.
  static const double rotationSharpness = 24;

  /// Starting x of the bullet in world units.
  static const double bulletStartX = 0;

  /// Starting y of the bullet: the middle of the corridor.
  static const double bulletStartY = worldHeight / 2;

  // ---------------------------------------------------------------------------
  // Input
  // ---------------------------------------------------------------------------

  /// How long a tap that arrives during a hit-stop stays buffered, in seconds.
  static const double inputBufferTime = 0.08;

  // ---------------------------------------------------------------------------
  // Camera
  // ---------------------------------------------------------------------------

  /// Horizontal position of the bullet on screen, as a fraction of the view
  /// width from the left. Leaves more room to see what's coming.
  static const double cameraLeadFraction = 0.28;

  // ---------------------------------------------------------------------------
  // Trail
  // ---------------------------------------------------------------------------

  /// Number of samples kept in the trail ribbon.
  static const int trailSamples = 56;

  /// Fixed steps between trail samples.
  static const int trailSampleEvery = 2;

  /// Width of the trail ribbon at the bullet, in world units.
  static const double trailWidth = 18;

  // ---------------------------------------------------------------------------
  // Surface sparks
  // ---------------------------------------------------------------------------

  /// Maximum number of live sparks.
  static const int sparkCapacity = 96;

  /// Sparks spawned per second while sliding on a surface.
  static const double sparkRate = 90;

  /// Spark lifetime in seconds.
  static const double sparkLife = 0.35;

  // ---------------------------------------------------------------------------
  // Run rules
  // ---------------------------------------------------------------------------

  /// Shields at the start of a run. Losing the last one ends the run.
  static const int startingShields = 3;

  /// Invulnerability after losing a shield, in seconds.
  static const double invulnerableTime = 1.5;

  // ---------------------------------------------------------------------------
  // Scoring
  // ---------------------------------------------------------------------------

  /// Points per meter travelled.
  static const int pointsPerMeter = 1;

  /// Base points for killing a bad guy, multiplied by the combo.
  static const int badGuyPoints = 100;

  /// Points lost for hitting a good guy.
  static const int goodGuyPenalty = 150;

  /// Time window to keep a combo going, in seconds.
  static const double comboWindow = 2.5;

  /// Highest combo multiplier.
  static const int maxCombo = 8;
}
