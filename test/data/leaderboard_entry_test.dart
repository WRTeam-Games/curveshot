import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

LeaderboardEntry _entry({int bulletColor = 0}) => LeaderboardEntry(
  id: 'a',
  name: 'ACE',
  score: 1200,
  distanceMeters: 300,
  badKills: 4,
  goodHits: 0,
  propsBroken: 2,
  bestCombo: 3,
  seed: 7,
  playedAt: DateTime(2026, 12, 8, 14, 30),
  appVersion: '1.0.0',
  bulletColor: bulletColor,
);

void main() {
  test('the bullet colour survives a JSON round trip', () {
    final back = LeaderboardEntry.fromJson(_entry(bulletColor: 4).toJson());
    expect(back.bulletColor, 4);
  });

  test('entries saved before bullet colours load as the first colour', () {
    final json = _entry().toJson()..remove('bulletColor');
    expect(LeaderboardEntry.fromJson(json).bulletColor, 0);
  });

  test('the CSV export names the bullet colour', () {
    final csv = leaderboardCsv([_entry(bulletColor: 3)]).trim().split('\n');
    expect(csv.first.split(',').last, 'bullet');
    expect(csv.last.split(',').last, 'Gold');
  });
}
