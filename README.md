# CurveShot

CurveShot is a one-button arcade mini game made for people walking up to a Cloud9 booth at an event. You are a bullet flying through a neon corridor. Tap to flip gravity: the bullet keeps its speed and curves smoothly up or down, riding the floor or the ceiling. A run is short, anyone understands the control in seconds, and every score goes on a leaderboard stored on the device.

> Status: early development. The flight, the endless self-generating level (spikes, walls, tunnels, cogs, saws, moving pillars), the speed ramp and shields are playable. Enemies, scoring and the leaderboard are next.

**Hosted build:** [placeholder: itch.io link]

**Main platform:** [placeholder: web on itch.io, plus Windows or macOS for the booth]

## Controls

| Action | Input |
|---|---|
| Flip gravity | Tap, mouse click, Space, W, Up arrow, or gamepad A |

The run is endless. Hitting an obstacle costs one of 3 shields; losing the last one ends the run.

## How the level is generated

The level builds itself in chunks about 1.5 screens wide, from a seed (the same seed always gives the same level). For each chunk the generator first flies a simulated bullet through it with the real physics code and a human-like tapping rhythm. That flight is the *safe path*. Patterns then place obstacles anywhere except within a clearance of the safe path, so every chunk can be beaten. The clearance shrinks as you go but never below a fixed minimum. A test generates 10,000 chunks and checks that no obstacle ever comes near the safe path, and another replays the safe path's taps through a real run for six minutes without a single hit.

## Requirements

- Flutter 3.47.7 (stable channel, the version CI uses), Dart 3.13
- Targets: Web, Windows, macOS, Linux, Android, iOS

## Run

```bash
flutter pub get
```

```bash
flutter run -d chrome
```

Other devices: `flutter run -d macos`, `flutter run -d windows`, `flutter run -d linux`, or a connected phone (`flutter devices` lists them).

## Build

```bash
flutter build web --wasm
```

```bash
flutter build windows
```

```bash
flutter build macos
```

## Tests and lints

```bash
flutter analyze
```

```bash
flutter test
```

## For booth staff

[placeholder: starting a run, resetting the leaderboard, removing a name. These arrive with the leaderboard and staff menu.]

## Project layout

```
lib/
  app/        theme, palette, routes
  core/       tuning numbers, seeded RNG, object pool, fixed-step clock
  game/       Flame game: bullet physics and rendering, world, effects
  ui/         screens and widgets
test/         unit, game and widget tests
```

Gameplay rules (physics, input, run state) are plain Dart with no Flutter imports, so they are easy to test. Every gameplay number lives in `lib/core/tuning.dart`.

## JetBrains tools used

[placeholder: list each JetBrains tool used (for example IntelliJ IDEA with the Flutter and Dart plugins, Junie) and what it did.]

## Licence

MIT, see [LICENSE](LICENSE). Third-party packages and assets are listed in [CREDITS.md](CREDITS.md).
