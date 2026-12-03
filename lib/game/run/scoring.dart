import 'dart:math' as math;

import 'package:curveshot/core/tuning.dart';

/// Score, combo and run stats. Pure rules, no Flutter.
class Scoring {
  /// Creates a fresh score.
  new();

  /// Points from events (kills, props, penalties).
  int eventPoints = 0;

  /// Whole meters already counted.
  int countedMeters = 0;

  /// Current combo multiplier (1 when no combo is running).
  int combo = 1;

  /// Seconds left before the combo resets.
  double comboTimer = 0;

  /// Highest multiplier reached.
  int bestCombo = 1;

  /// Bad guys killed.
  int badKills = 0;

  /// Good guys hit.
  int goodHits = 0;

  /// Props broken.
  int propsBroken = 0;

  /// Total score. Never below zero.
  int get score =>
      math.max(0, countedMeters * GameTuning.pointsPerMeter + eventPoints);

  /// Points level: 1 at the start, +1 at every milestone. Every kill, prop,
  /// target and near miss is multiplied by it.
  int get level => 1 + countedMeters ~/ GameTuning.milestoneMeters;

  /// Fraction of the combo window left, 0 to 1.
  double get comboFraction =>
      combo <= 1 ? 0 : (comboTimer / GameTuning.comboWindow).clamp(0.0, 1.0);

  /// Clears everything.
  void reset() {
    eventPoints = countedMeters = badKills = goodHits = propsBroken = 0;
    combo = bestCombo = 1;
    comboTimer = 0;
  }

  /// Counts distance up to [meters]. Only ever moves forward.
  void addDistance(double meters) {
    final whole = meters.floor();
    if (whole > countedMeters) countedMeters = whole;
  }

  /// Advances the combo timer.
  void tick(double dt) {
    if (comboTimer > 0) {
      comboTimer -= dt;
      if (comboTimer <= 0) {
        comboTimer = 0;
        combo = 1;
      }
    }
  }

  void _bumpCombo() {
    combo = comboTimer > 0 ? combo + 1 : 1;
    comboTimer = GameTuning.comboWindow;
    bestCombo = math.max(bestCombo, combo);
  }

  /// A bad guy was killed. Returns the points awarded.
  int badGuyKilled() {
    _bumpCombo();
    badKills++;
    final points = GameTuning.badGuyPoints * combo * level;
    eventPoints += points;
    return points;
  }

  /// A good guy was hit. Returns the (negative) points.
  int goodGuyHit() {
    goodHits++;
    // Twice what a bad guy would have paid right now, at this combo.
    final penalty =
        GameTuning.goodGuyPenaltyFactor *
        GameTuning.badGuyPoints *
        combo *
        level;
    _resetCombo();
    // Keep the total from going below zero.
    final before = score;
    eventPoints -= penalty;
    final after = score;
    if (after == 0) {
      eventPoints = -countedMeters * GameTuning.pointsPerMeter;
    }
    return after - before;
  }

  /// A target was hit: worth [GameTuning.targetPoints] times the combo.
  /// Counts as a prop in the stats. Returns the points awarded.
  int targetHit() {
    _bumpCombo();
    propsBroken++;
    final points = GameTuning.targetPoints * combo * level;
    eventPoints += points;
    return points;
  }

  /// A prop worth [points] was broken. Extends the combo.
  int propBroken(int points) {
    _bumpCombo();
    propsBroken++;
    final scaled = points * level;
    eventPoints += scaled;
    return scaled;
  }

  /// A shield orb was caught with every shield full: worth
  /// [GameTuning.shieldOrbPoints] times the level. Doesn't touch the combo.
  int shieldOrbBonus() {
    final points = GameTuning.shieldOrbPoints * level;
    eventPoints += points;
    return points;
  }

  /// The bullet skimmed past an obstacle. Doesn't touch the combo.
  int nearMiss() {
    final points = GameTuning.nearMissPoints * level;
    eventPoints += points;
    return points;
  }

  /// The bullet hit an obstacle.
  void obstacleHit() => _resetCombo();

  void _resetCombo() {
    combo = 1;
    comboTimer = 0;
  }
}
