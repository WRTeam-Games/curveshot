import 'package:curveshot/app/palette.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('one bullet colour name per colour', () {
    expect(Palette.bulletColors.length, GameSettings.bulletColorCount);
    expect(Palette.bulletColorNames.length, GameSettings.bulletColorCount);
  });

  test('the bullet colour survives a JSON round trip', () {
    const s = GameSettings(bulletColor: 3);
    expect(GameSettings.fromJson(s.toJson()).bulletColor, 3);
  });

  test('a missing or out-of-range bullet colour falls back safely', () {
    expect(GameSettings.fromJson(const {}).bulletColor, 0);
    expect(
      GameSettings.fromJson(const {'bulletColor': 99}).bulletColor,
      GameSettings.bulletColorCount - 1,
    );
    expect(GameSettings.fromJson(const {'bulletColor': -4}).bulletColor, 0);
    expect(GameSettings.fromJson(const {'bulletColor': 'pink'}).bulletColor, 0);
  });

  test('hot() mixes a colour toward white', () {
    expect(
      Palette.hot(Palette.magenta, 0).toARGB32(),
      Palette.magenta.toARGB32(),
    );
    expect(Palette.hot(Palette.magenta, 1).toARGB32(), 0xFFFFFFFF);
  });
}
