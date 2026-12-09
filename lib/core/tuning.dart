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

  /// Seconds between losing the last shield and the game-over screen: the
  /// crash lands, and taps or flip keys still being mashed die away
  /// instead of typing into the name entry. Ending the run from the pause
  /// menu shows it at once.
  static const double runOverDelay = 0.8;

  /// Below this smoothed frame rate the game is struggling ...
  static const double autoLowFps = 45;

  /// ... and after this many seconds of it, it drops to Low graphics for
  /// the rest of the session (the saved setting is left alone).
  static const double autoLowAfter = 3;

  // ---------------------------------------------------------------------------
  // World
  // ---------------------------------------------------------------------------

  /// Height of the play area in world units. The camera always shows exactly
  /// this height.
  static const double worldHeight = 720;

  /// Widest aspect ratio the camera shows. Wider screens are letterboxed so
  /// ultrawide players don't see further ahead.
  static const double maxAspectRatio = 21 / 9;

  /// Narrowest aspect ratio the camera shows. Taller screens (a phone held
  /// upright) get a centred band of this shape. 4:3, so tablets and 4:3
  /// monitors still fill the screen.
  static const double minAspectRatio = 4 / 3;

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

  /// Gravity acceleration in units/s². The bullet crosses half the screen
  /// from rest in about 0.66 s: curves are smooth but answer quickly.
  static const double gravity = 2000;

  /// Vertical speed cap in units/s. Keeps the climb angle at about 56° at
  /// the start speed and about 35° at top speed.
  static const double maxFallSpeed = 700;

  /// Run speed at the start of a run, in units/s. Crosses a 16:9 screen
  /// (1280 units wide) in about 2.7 s.
  static const double startSpeed = 470;

  /// Extra speed at the very start, as a fraction of [startSpeed]. The run
  /// opens with the bullet just fired, then it eases off before the long
  /// climb to [maxSpeed].
  static const double launchBoost = 0.7;

  /// Meters over which the launch boost fades away.
  static const double launchFadeMeters = 12;

  /// Speed cap as a multiple of [startSpeed].
  static const double maxSpeedFactor = 2.1;

  /// Speed cap in units/s.
  static const double maxSpeed = startSpeed * maxSpeedFactor;

  /// Capsule radius (half thickness) of the bullet, in world units.
  static const double bulletRadius = 10;

  /// Half the length of the capsule's core segment, in world units.
  static const double bulletHalfLength = 16;

  /// How fast the nose turns toward the velocity direction, per second.
  /// Higher is snappier.
  static const double rotationSharpness = 24;

  /// Within this distance of the floor or ceiling the nose levels out, so
  /// the bullet lands flat and slides sideways instead of diving nose-first
  /// into the surface.
  static const double landingFlare = 70;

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
  static const double cameraLeadFraction = 0.22;

  // ---------------------------------------------------------------------------
  // Trail
  // ---------------------------------------------------------------------------

  /// Number of samples kept in the trail ribbon.
  static const int trailSamples = 56;

  /// Fixed steps between trail samples.
  static const int trailSampleEvery = 2;

  /// Width of the trail ribbon at the bullet, in world units.
  static const double trailWidth = 13;

  /// Seconds the bullet colour picker waits before picking the last
  /// colour on its own.
  static const double bulletPickSeconds = 5;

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
  // Collision
  // ---------------------------------------------------------------------------

  /// Capsule core starts this far behind the bullet centre.
  static const double bulletBackExtent = bulletHalfLength;

  /// Capsule core ends this far ahead of the bullet centre (the nose).
  static const double bulletFrontExtent = bulletHalfLength + 8;

  /// Furthest any part of the bullet reaches from its centre.
  static const double bulletReach = bulletFrontExtent + bulletRadius;

  /// Bullet is pushed back this far when it hits an obstacle.
  static const double knockback = 70;

  /// Hit-stop on losing a shield, in seconds.
  static const double shieldHitStop = 0.06;

  // ---------------------------------------------------------------------------
  // Level generation
  // ---------------------------------------------------------------------------

  /// Width of one chunk: about 1.5 screens at 16:9.
  static const double chunkWidth = 1920;

  /// Chunks kept generated ahead of the one the bullet is in.
  static const int chunksAhead = 2;

  /// A chunk is recycled once its end is this far behind the bullet.
  static const double chunkReleaseBehind = 1400;

  /// Width of the empty runway at the start of every run.
  static const double runwayWidth = 2600;

  /// Shortest and longest pattern segment.
  static const double segmentMinWidth = 620;

  /// Longest pattern segment.
  static const double segmentMaxWidth = 920;

  /// Width of the breathers placed around a newly introduced pattern.
  static const double introBreatherWidth = 420;

  /// A breather is forced after this many pattern segments in a row.
  static const int segmentsPerBreather = 3;

  /// Safe-path flips are at least this far apart, in seconds.
  static const double minFlipInterval = 0.36;

  /// Safe-path flips are at most this far apart, in seconds.
  static const double maxFlipInterval = 1.7;

  /// Chance that a safe-path flip comes quickly after the last one, so the
  /// path weaves through the middle of the corridor instead of always
  /// sweeping from floor to ceiling.
  static const double quickFlipChance = 0.55;

  /// Longest gap for a quick flip, in seconds.
  static const double quickFlipMax = 0.7;

  /// Gap between the safe path and any obstacle at the start of a run,
  /// measured past the bullet's reach.
  static const double startClearance = 120;

  /// Smallest gap ever allowed. This floor is what "playable" means.
  static const double minClearance = 30;

  /// Meters over which clearance shrinks from start to minimum.
  static const double clearanceRampMeters = 1500;

  /// Meters over which speed rises to [maxSpeed].
  static const double speedRampMeters = 1200;

  /// Obstacle density at the start, 0 to 1.
  static const double startDensity = 0.35;

  /// Meters over which density approaches 1. It keeps rising after the
  /// speed cap.
  static const double densityRampMeters = 1400;

  // ---------------------------------------------------------------------------
  // Patterns: distance (m) at which each one first appears, and its weight.
  // ---------------------------------------------------------------------------

  /// Spike rows.
  static const double spikesFrom = 0;

  /// Walls with a gap.
  static const double wallsFrom = 40;

  /// Narrowing tunnel.
  static const double tunnelFrom = 110;

  /// Spinning cogs.
  static const double cogsFrom = 190;

  /// Saws on rails.
  static const double sawsFrom = 280;

  /// Moving pillars.
  static const double pillarsFrom = 380;

  /// Relative pick weight of spike rows.
  static const double spikesWeight = 1;

  /// Relative pick weight of walls.
  static const double wallsWeight = 1.1;

  /// Relative pick weight of tunnels.
  static const double tunnelWeight = 0.7;

  /// Relative pick weight of cogs.
  static const double cogsWeight = 0.9;

  /// Relative pick weight of saws.
  static const double sawsWeight = 0.9;

  /// Relative pick weight of pillars.
  static const double pillarsWeight = 0.9;

  // ---------------------------------------------------------------------------
  // Obstacle sizes
  // ---------------------------------------------------------------------------

  /// Width of one spike.
  static const double spikeWidth = 36;

  /// Spike height range.
  static const double spikeMinHeight = 38;

  /// Spike height range.
  static const double spikeMaxHeight = 70;

  /// Wall thickness range.
  static const double wallMinThickness = 34;

  /// Wall thickness range.
  static const double wallMaxThickness = 60;

  /// Width of one tunnel block.
  static const double tunnelBlockWidth = 64;

  /// Extra room at the mouth of a tunnel, shrinking to zero at its end.
  static const double tunnelMouthExtra = 170;

  /// Cog radius range.
  static const double cogMinRadius = 34;

  /// Cog radius range.
  static const double cogMaxRadius = 62;

  /// Cog spin range in radians/s.
  static const double cogMaxSpin = 2.6;

  /// Saw radius range.
  static const double sawMinRadius = 28;

  /// Saw radius range.
  static const double sawMaxRadius = 44;

  /// Saw rail length range.
  static const double sawMinRail = 120;

  /// Saw rail length range.
  static const double sawMaxRail = 280;

  /// Pillar width.
  static const double pillarWidth = 58;

  /// Pillar travel (amplitude) range.
  static const double pillarMinTravel = 40;

  /// Pillar travel (amplitude) range.
  static const double pillarMaxTravel = 130;

  /// Smallest pillar height at the low point of its motion.
  static const double pillarMinHeight = 24;

  // ---------------------------------------------------------------------------
  // Stickmen and props
  // ---------------------------------------------------------------------------

  /// Stickman hitbox height.
  static const double stickmanHeight = 78;

  /// Stickman hitbox width.
  static const double stickmanWidth = 30;

  /// Bad guys per chunk at the start and at full density.
  static const double badGuysStart = 2;

  /// Bad guys per chunk at full density.
  static const double badGuysMax = 5;

  /// Good guys per chunk at the start.
  static const double goodGuysStart = 1;

  /// Good guys per chunk at full density.
  static const double goodGuysMax = 3;

  /// Props per chunk at the start.
  static const double propsStart = 2;

  /// Props per chunk at full density.
  static const double propsMax = 4;

  /// Extra actors placed in each breather segment.
  static const int breatherBonusActors = 3;

  /// A bad guy counts as "on the path" if the path passes this close to the
  /// surface he stands on.
  static const double badGuyPathReach = 72;

  /// Good guys keep at least this far past the bullet's reach from the
  /// safe path, so following it never forces a penalty.
  static const double goodGuyPathGap = 24;

  /// Points for each prop type.
  static const int cratePoints = 25;

  /// Points for a barrel.
  static const int barrelPoints = 40;

  /// Points for a glass pane.
  static const int glassPoints = 50;

  /// Points for a bottle stack.
  static const int bottlesPoints = 60;

  /// Base points for a target board, multiplied by the combo like a bad
  /// guy. Targets hang in open air off the floor and ceiling, so they are
  /// harder to hit and worth more.
  static const int targetPoints = 150;

  /// How far off a tap may be, as a fraction of the time since the last
  /// flip, and still fly through every target. Targets (and shield orbs)
  /// are only placed where the bullet still passes through them when the
  /// tap before them comes this early or late.
  static const double targetTimingSlack = 0.1;

  /// Safety margin, in world units, between the widest mistimed path and
  /// the edge of a target's hit circle.
  static const double targetSlackMargin = 6;

  /// Extra catch reach for bad guys, so skimming just past a squad still
  /// mows it down.
  static const double badGuyHitAssist = 40;

  /// Extra catch reach for crates, barrels, glass and bottles.
  static const double propHitAssist = 28;

  /// The bullet passing this close to an obstacle without touching it
  /// counts as a near miss, in world units past the bullet's radius.
  static const double nearMissGap = 22;

  /// Points for a near miss.
  static const int nearMissPoints = 50;

  /// Distance between milestones, in meters. Each one raises the points
  /// level by one.
  static const double milestoneMeters = 250;

  // ---------------------------------------------------------------------------
  // Run rules
  // ---------------------------------------------------------------------------

  /// Shields at the start of a run. Losing the last one ends the run.
  static const int startingShields = 3;

  /// Invulnerability after losing a shield, in seconds.
  static const double invulnerableTime = 1.5;

  // ---------------------------------------------------------------------------
  // Shield orbs
  // ---------------------------------------------------------------------------

  /// Chance that a chunk gets a shield orb on its safe path.
  static const double shieldOrbChance = 0.12;

  /// Distance in meters before which no shield orb appears.
  static const double shieldOrbFrom = 150;

  /// Diameter of a shield orb's round hitbox.
  static const double shieldOrbSize = 48;

  /// Base points for a shield orb caught with every shield already full,
  /// multiplied by the points level.
  static const int shieldOrbPoints = 200;

  // ---------------------------------------------------------------------------
  // Scoring
  // ---------------------------------------------------------------------------

  /// Points per meter travelled.
  static const int pointsPerMeter = 1;

  /// Base points for killing a bad guy, multiplied by the combo.
  static const int badGuyPoints = 100;

  /// Hitting a good guy costs this many times what killing a bad guy would
  /// have paid at that moment (same combo and level).
  static const int goodGuyPenaltyFactor = 2;

  /// Time window to keep a combo going, in seconds.
  static const double comboWindow = 2.5;

  /// The combo sound rises in pitch with each step up to this combo, then
  /// holds. The combo itself has no cap.
  static const int comboPitchSteps = 12;
}
