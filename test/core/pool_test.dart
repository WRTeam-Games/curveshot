import 'package:curveshot/core/pool.dart';
import 'package:flutter_test/flutter_test.dart';

class _Thing {
  int value = 0;
}

void main() {
  test('pool reuses released objects', () {
    final pool = Pool<_Thing>(
      _Thing.new,
      prefill: 2,
      onRelease: (t) => t.value = 0,
    );
    expect(pool.freeCount, 2);
    final a = pool.acquire()..value = 5;
    pool.release(a);
    final b = pool.acquire();
    expect(identical(a, b), isTrue);
    expect(b.value, 0);
    expect(pool.createdCount, 2);
  });

  test('pool grows only when empty', () {
    final pool = Pool<_Thing>(_Thing.new);
    final items = List.generate(3, (_) => pool.acquire());
    expect(pool.createdCount, 3);
    expect(pool.inUseCount, 3);
    items.forEach(pool.release);
    expect(pool.inUseCount, 0);
    pool.acquire();
    expect(pool.createdCount, 3);
  });
}
