import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/data/leaderboard/prefs_leaderboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../helpers/fakes.dart';

void main() {
  late PrefsLeaderboardRepository repo;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    repo = PrefsLeaderboardRepository();
  });

  test('adds and sorts best first, names may repeat', () async {
    await repo.add(entry('A', 100, id: '1'));
    await repo.add(entry('B', 300, id: '2'));
    await repo.add(entry('A', 200, id: '3'));
    final all = await repo.getAll();
    expect(all.map((e) => e.id), ['2', '3', '1']);
    expect((await repo.getTop(2)).length, 2);
  });

  test('keeps at most 500 entries, dropping the lowest', () async {
    for (var i = 0; i < PrefsLeaderboardRepository.maxEntries + 5; i++) {
      await repo.add(entry('P', i, id: 'e$i'));
    }
    final all = await repo.getAll();
    expect(all.length, PrefsLeaderboardRepository.maxEntries);
    expect(all.last.score, 5);
  });

  test('deletes one entry and clears a day', () async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await repo.add(entry('OLD', 50, id: 'old', at: yesterday));
    await repo.add(entry('NEW', 60, id: 'new'));
    await repo.add(entry('DEL', 70, id: 'del'));
    await repo.delete('del');
    await repo.clearDay(DateTime.now());
    final all = await repo.getAll();
    expect(all.map((e) => e.id), ['old']);
  });

  test('corrupt data resets instead of crashing', () async {
    await SharedPreferencesAsync().setString('leaderboard', '{not json');
    expect(await repo.getAll(), isEmpty);
    await SharedPreferencesAsync().setString(
      'leaderboard',
      '{"version":1,"entries":[{"id":3}]}',
    );
    expect(await repo.getAll(), isEmpty);
    await repo.add(entry('OK', 10));
    expect((await repo.getAll()).length, 1);
  });

  test('round trips every field and exports CSV', () async {
    final e = entry('Neo, "1"', 42, id: 'x');
    await repo.add(e);
    final back = (await repo.getAll()).single;
    expect(back.toJson(), e.toJson());
    final csv = leaderboardCsv([back]);
    expect(csv.split('\n').first, startsWith('rank,name,score'));
    expect(csv, contains('"Neo, ""1"""'));
  });
}
