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
    expect(NameRules.validate('SHITHEAD'), isNotNull);
    expect(NameRules.validate('BIG DICK'), isNotNull);
    expect(NameRules.validate('S3XY'), isNotNull);
    expect(NameRules.validate('fckboy'), isNotNull);
  });

  test('real names that contain a short rude word are allowed', () {
    for (final name in [
      'SHITAL',
      'ARSENAL',
      'HANCOCK',
      'ESSEX',
      'DICKSON',
      'PAKIZA',
      'SPICER',
      'GRAPE',
      'CUMMINGS',
    ]) {
      expect(NameRules.validate(name), isNull, reason: name);
    }
  });

  test('clean trims and collapses spaces', () {
    expect(NameRules.clean('  A   B '), 'A B');
  });
}
