import 'package:curveshot/core/tuning.dart';
import 'package:curveshot/game/bullet/bullet_body.dart';
import 'package:curveshot/game/curveshot_game.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FlameTester<CurveshotGame>(
      () => CurveshotGame(seed: 3),
      gameSize: Vector2(1280, 720),
    )
    ..testGameWidget(
      'bullet gets clamped at the floor and the camera follows it',
      setUp: (game, tester) async {
        for (var i = 0; i < 120; i++) {
          game.update(1 / 60);
        }
      },
      verify: (game, tester) async {
        final bullet = game.run.bullet;
        expect(bullet.contact, SurfaceContact.floor);
        expect(bullet.y, GameTuning.floorY - GameTuning.bulletRadius);
        expect(
          game.camera.viewfinder.zoom,
          closeTo(game.size.y / GameTuning.worldHeight, 1e-6),
        );
        expect(game.camera.viewfinder.position.x, closeTo(bullet.x, 10));
      },
    )
    ..testGameWidget(
      'flip sends the bullet to the ceiling',
      setUp: (game, tester) async {
        game.flip();
        for (var i = 0; i < 120; i++) {
          game.update(1 / 60);
        }
      },
      verify: (game, tester) async {
        expect(game.run.bullet.contact, SurfaceContact.ceiling);
        expect(game.run.flips, 1);
      },
    );
}
