import 'package:curveshot/core/number_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('groups digits in threes with commas', () {
    expect(groupDigits(0), '0');
    expect(groupDigits(999), '999');
    expect(groupDigits(1000), '1,000');
    expect(groupDigits(10000), '10,000');
    expect(groupDigits(123456), '123,456');
    expect(groupDigits(1234567), '1,234,567');
    expect(groupDigits(-1500), '-1,500');
  });
}
