import 'package:curveshot/data/leaderboard/name_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('valid names pass', () {
    expect(NameRules.validate('ACE'), isNull);
    expect(NameRules.validate('  Neo 99 '), isNull);
    expect(NameRules.validate('ABCDEFGHIJKL'), isNull);
  });

  test('length and characters are checked', () {
    expect(NameRules.validate(''), isNotNull);
    expect(NameRules.validate('   '), isNotNull);
    expect(NameRules.validate('ABCDEFGHIJKLM'), isNotNull);
    expect(NameRules.validate('<script>'), isNotNull);
  });

  test('profanity is blocked, including letter swaps', () {
    expect(NameRules.validate('SHIT'), isNotNull);
    expect(NameRules.validate('5H1T'), isNotNull);
    expect(NameRules.validate('f u c k'), isNotNull);
    expect(NameRules.validate('CLASSIC'), isNull);
  });

  test('clean trims and collapses spaces', () {
    expect(NameRules.clean('  A   B '), 'A B');
  });
}
