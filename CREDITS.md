# Credits

Every third-party package, font, sound and image used by CurveShot, with its licence.

## Original assets

| Asset | Source | Licence |
|---|---|---|
| App logo and icons (`assets/branding/`) | Supplied by WRTeam Games [placeholder: say who made it and with which tool] | [placeholder: confirm licence] |
| All in-game graphics (bullet, stickmen, props, obstacles, effects, backgrounds) | Drawn in code with vector shapes, no image files | MIT |
| Gameplay GIF (`media/gameplay.gif`) | Rendered from the game itself | MIT |

## Fonts

| Font | Source | Licence |
|---|---|---|
| Orbitron (variable, `assets/fonts/Orbitron-Variable.ttf`) | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/orbitron), by The Orbitron Project Authors | SIL Open Font License 1.1 (`assets/fonts/Orbitron-OFL.txt`) |

## Audio

| Asset | Source | Licence |
|---|---|---|
| All sound effects (including the opening shot) and the music loop (`assets/audio/`) | Synthesized from code by [`tool/sound/generate_sounds.py`](tool/sound/generate_sounds.py) (oscillators, filtered noise, envelopes). No samples or recordings are used. | MIT, same as the code |

## Dart and Flutter packages

| Package | Use | Licence |
|---|---|---|
| [flutter](https://github.com/flutter/flutter) | UI framework | BSD-3-Clause |
| [flame](https://pub.dev/packages/flame) | Game loop, components, camera | MIT |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | App state | MIT |
| [flutter_soloud](https://pub.dev/packages/flutter_soloud) | Low-latency sound effects and music (built without the optional VST3 SDK) | MIT, with the bundled SoLoud engine under Zlib |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | Local leaderboard and settings storage | BSD-3-Clause |

### Development only (not shipped in the app)

| Package | Use | Licence |
|---|---|---|
| [flutter_test](https://api.flutter.dev/flutter/flutter_test/) | Tests | BSD-3-Clause |
| [flame_test](https://pub.dev/packages/flame_test) | Game tests | MIT |
| [shared_preferences_platform_interface](https://pub.dev/packages/shared_preferences_platform_interface) | In-memory storage for leaderboard tests | BSD-3-Clause |
| [mocktail](https://pub.dev/packages/mocktail) | Test mocks | MIT |
| [very_good_analysis](https://pub.dev/packages/very_good_analysis) | Lint rules | MIT |
| [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons) | Generates app icons from the logo | MIT |
