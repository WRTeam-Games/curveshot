import 'package:curveshot/core/play_band.dart';
import 'package:curveshot/core/tuning.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a 16:9 screen is all play area', () {
    final b = PlayBand.fit(1920, 1080);
    expect(b.left, 0);
    expect(b.top, 0);
    expect(b.width, 1920);
    expect(b.height, 1080);
    expect(b.isPortrait, isFalse);
    expect(b.worldWidth, closeTo(GameTuning.worldHeight * 16 / 9, 1e-9));
  });

  test('ultra-wide screens are letterboxed at the sides', () {
    final b = PlayBand.fit(3440, 1000);
    expect(b.height, 1000);
    expect(b.width, closeTo(1000 * GameTuning.maxAspectRatio, 1e-9));
    expect(b.left, closeTo((3440 - b.width) / 2, 1e-9));
    expect(b.isPortrait, isFalse);
  });

  test('an upright phone gets a centred band, full width', () {
    final b = PlayBand.fit(390, 844);
    expect(b.width, 390);
    expect(b.height, closeTo(390 / GameTuning.minAspectRatio, 1e-9));
    expect(b.top, closeTo((844 - b.height) / 2, 1e-9));
    expect(b.bottom, closeTo(b.top + b.height, 1e-9));
    expect(b.isPortrait, isTrue);
  });

  test('a 4:3 screen still fills', () {
    final b = PlayBand.fit(1024, 768);
    expect(b.top, 0);
    expect(b.width, 1024);
    expect(b.isPortrait, isFalse);
  });

  test('an empty screen gives an empty band', () {
    final b = PlayBand.fit(0, 0);
    expect(b.width, 0);
    expect(b.worldWidth, 0);
  });
}
