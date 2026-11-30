import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/run/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('distance counts one point per meter, only forward', () {
    final s = Scoring()..addDistance(12.7);
    expect(s.score, 12);
    s.addDistance(5);
    expect(s.score, 12);
  });

  test('combo keeps rising within the window, with no cap', () {
    final s = Scoring();
    expect(s.badGuyKilled(), GameTuning.badGuyPoints);
    expect(s.combo, 1);
    expect(s.badGuyKilled(), GameTuning.badGuyPoints * 2);
    s.propBroken(25);
    expect(s.combo, 3);
    for (var i = 0; i < 20; i++) {
      s.badGuyKilled();
    }
    expect(s.combo, 23);
    expect(s.bestCombo, 23);
    expect(s.badGuyKilled(), GameTuning.badGuyPoints * 24);
  });

  test('combo resets after the window', () {
    final s = Scoring()
      ..badGuyKilled()
      ..badGuyKilled()
      ..tick(GameTuning.comboWindow + 0.01);
    expect(s.combo, 1);
    expect(s.badGuyKilled(), GameTuning.badGuyPoints);
  });

  test('good guy costs points, resets combo, never below zero', () {
    final s = Scoring()
      ..addDistance(100)
      ..badGuyKilled()
      ..badGuyKilled();
    expect(s.goodGuyHit(), -GameTuning.goodGuyPenalty);
    expect(s.combo, 1);
    final low = Scoring()
      ..addDistance(20)
      ..goodGuyHit();
    expect(low.score, 0);
    low.addDistance(30);
    expect(low.score, 10);
  });

  test('obstacle hit resets the combo', () {
    final s = Scoring()
      ..badGuyKilled()
      ..badGuyKilled()
      ..obstacleHit();
    expect(s.combo, 1);
    expect(s.comboFraction, 0);
  });

  test('targets are worth more than bad guys and use the combo', () {
    final s = Scoring();
    expect(s.targetHit(), GameTuning.targetPoints);
    expect(s.combo, 1);
    expect(s.targetHit(), GameTuning.targetPoints * 2);
    expect(s.propsBroken, 2);
    expect(GameTuning.targetPoints, greaterThan(GameTuning.badGuyPoints));
  });
}
