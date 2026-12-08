# CurveShot

![CurveShot gameplay](media/gameplay.gif)

CurveShot is a one-button arcade mini-game made for people walking up to a Cloud9 booth at an event. You are a neon bullet flying through an endless corridor. Tap to flip gravity: the bullet keeps its speed and curves smoothly up or down, riding the floor or the ceiling. Shoot through the red-orange robot bad guys and gold targets for points, spare the white good guys with halos, and dodge spikes, walls, cogs, saws and moving pillars (everything that hurts glows hot pink). Anyone understands the control in seconds, every run ends with your name on a leaderboard stored on the device, and the title screen plays itself to pull the next player in.

**Play in the browser:** https://wrteam-games.github.io/curveshot/ (published by the Pages workflow on every push to `main`)

**Main platform:** the web build above. For an offline booth machine, build for Windows or macOS (see Build below).

## How to play

Before every run you pick a neon bullet colour (Ice, Pink, Violet, Gold, Lime or White). Tap one to launch; with no input the last colour launches after 5 seconds.

On a phone, CurveShot plays full screen in landscape, or upright with the play area as a centred band and a tap anywhere on the screen flipping gravity. In a phone browser, Play also switches to full screen (and to landscape where the browser allows it).

| Action | Input |
|---|---|
| Flip gravity | Tap, mouse click, Space, W, Up arrow, or gamepad A |
| Pause | Pause button, Esc, P, or gamepad Start |
| Menus | Touch, mouse, Tab/arrow keys and Enter, or a gamepad |

- **Red-orange robots** (horns, glowing visor, gun, twitchy idle) are bad guys: +100 points times your combo.
- **White people** (round head, hands up, halo, calm bob) are good guys: hitting one costs twice what a bad guy would have paid at that moment, and resets your combo.
- **Anything hot pink** hurts: spikes, walls, pillars, cogs and saws all pulse pink.
- **Targets** (the gold rings with a turning crosshair, in midair) are worth more: +150 points times your combo. They are placed so that if your last tap was up to about 10% early or late, you still fly through them.
- **Props** (crates, barrels, glass, bottles) are worth 25 to 60 points and keep the combo going.
- **Shield orbs** (the cyan orbs with a shield on them) turn up now and then on the safe path after the first 150 m. Catch one to get back a lost shield, up to 3; with all 3 shields already, it pays +200 points (times the level).
- **Levels:** every 250 m the level goes up by one, and every kill, target, prop, near miss and penalty is multiplied by the level.
- **Combo:** each kill or prop within 2.5 s of the last raises the multiplier, with no upper limit. The ring around the combo number shows how much of that window is left.
- **Near misses:** skim past an obstacle without touching it for +50 (times the level).
- **Score** is the only number that matters: it climbs one point per meter and jumps with every kill, prop and near miss.
- **Shields:** you start with 3. Each obstacle hit costs one. Lose the last one and the run ends.
- The run is endless. It opens with a fast shot, eases off for the first stretch, then speeds up to more than twice the starting speed over about 1.2 km while the level keeps getting busier.
- When the bullet reaches the floor or ceiling it levels out and slides along it.

## Requirements

- Flutter 3.47.7 (stable channel, the version CI uses), Dart 3.13
- Targets: Web, Windows, macOS, Linux, Android, iOS (landscape)
- No network needed: fonts, sounds and art are bundled and the leaderboard is stored on the device.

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

Tagging a commit `v*` runs the release workflow, which builds Android, Web, Windows, macOS, Linux and an unsigned iOS app and attaches them to a GitHub Release.

## For booth staff

- **Start a run:** press Play on the title screen. The first run shows a one-screen tutorial; tap Start.
- **After a run:** the player types a name (up to 12 characters) on the on-screen keyboard or a real keyboard and presses OK. The run is saved straight away. If nobody touches anything for 30 seconds, the run is saved as "Guest" and the game goes back to the title screen.
- **Leaderboards:** the title screen shows today's top 5. Leaderboard shows Today and All-time, top 100 each.
- **Staff menu:** hold the CurveShot logo on the title screen for 3 seconds, or press Ctrl+Shift+S. From there you can:
  - **Reset today:** remove all of today's runs.
  - **Delete one entry:** press the bin icon next to it.
  - **Export CSV:** copy every entry as CSV to the clipboard, ready to paste into a spreadsheet.
  - **Clear all:** delete every run on this device (asks first).
  - **Graphics:** switch between High and Low (use Low on slow machines).
  - **FPS:** show or hide the debug FPS overlay.
- **Settings** (for players): music and effects volume, bullet colour, reduce motion, vibration, and replaying the tutorial.
- Names go through a simple profanity filter. The game pauses on its own if the window loses focus.

## How the level is generated

The level builds itself in chunks about 1.5 screens wide, from a seed (the same seed always gives the same level). For each chunk the generator first flies a simulated bullet through it with the real physics code and a human-like tapping rhythm. That flight is the *safe path*. Patterns then place obstacles anywhere except within a clearance of the safe path, so every chunk can be beaten. The clearance shrinks as you go but never below a fixed minimum. Enemies are placed in formations built around the safe path: squads of bad guys stand in a line wherever it slides along the floor or ceiling, target trails trace its curve through open air, and good guys stand nearby as temptations but never on it, so following it never forces a penalty.

Two tests check this: one generates 10,000 chunks and verifies that no obstacle ever comes near the safe path, and another replays the safe path's taps through a real run for six minutes without a single obstacle hit or good guy hit.

Everything in the level is drawn from one material: dark steel panels with an electric-blue neon rim, in front of a synthwave sky with a striped sun, a skyline and a grid floor. Obstacles grow out of the floor and ceiling in that same steel, and everything that hurts glows hot pink and pulses together, like a warning light. Characters and targets are drawn in code as neon tubes: a blurred halo, a bloom and a white-hot core.

## Project layout

```
lib/
  app/        theme, palette, routes
  core/       tuning numbers, seeded RNG, object pool, fixed-step clock, geometry
  game/       Flame game: physics, run rules, scoring, generator, actors, effects
  data/       leaderboard and settings storage
  services/   audio (flutter_soloud) and haptics
  ui/         screens, overlays and widgets
tool/sound/   the script that synthesizes every sound and the music
tool/branding/ the script that cuts out the emblem and makes the link-preview image and favicons
test/         unit, game and widget tests
```

Gameplay rules (physics, scoring, generator, difficulty, run state) are plain Dart with no Flutter imports, so they are easy to test. Every gameplay number lives in `lib/core/tuning.dart`. The game simulates at a fixed 120 Hz with render interpolation, and particles, obstacles, chunks and actors are pooled so play doesn't allocate.

## Tests and lints

```bash
flutter analyze
```

```bash
flutter test
```

## JetBrains tools used

- **IntelliJ IDEA 2026.3** with the Dart and Flutter plugins manages the project: it runs `flutter pub get`, keeps the module settings in `curveshot.iml` and `.idea/`, and its grammar and spelling inspection found three problems in this README, which were fixed. The Junie plugin is installed in IntelliJ so Junie can work through the IDE.
- **Junie (JetBrains coding agent, Junie CLI)** wrote the project's agent guidelines ([`.junie/guidelines.md`](.junie/guidelines.md)). It fixed a settings-loading bug on the game screen, plus a timer leak it found on its own. It also reviewed the neon redesign and fixed the two issues it found: per-frame allocations and a narrow-screen overflow. Each change has its own commit and tests. Details in [AI_SHOWCASE.md](AI_SHOWCASE.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and the [code of conduct](CODE_OF_CONDUCT.md).

## Licence

MIT, see [LICENSE](LICENSE). Third-party packages and assets are listed in [CREDITS.md](CREDITS.md). All sound effects and music are synthesized by `tool/sound/generate_sounds.py`.
