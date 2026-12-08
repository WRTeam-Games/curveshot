# CurveShot Project Guidelines

## Naming and architecture
- Always write the game name exactly as `CurveShot`.
- Keep gameplay logic—physics, scoring, generation, difficulty, and run state—in plain Dart with no Flutter imports. Keep Flutter/Flame presentation and UI concerns at the edges.
- Every gameplay number belongs in `lib/core/tuning.dart` (`GameTuning`); reference tuning constants instead of duplicating or hardcoding gameplay values elsewhere.
- Simulate at a fixed 120 Hz and interpolate for rendering. Do not allocate in update or render paths: reuse `Paint`, `Path`, typed buffers, and pooled objects.
- Use `SeededRng` from `lib/core/rng.dart` for seeded gameplay randomness so runs and generated levels are reproducible across platforms.

## Dart and analysis
- Target Dart 3.13 and follow the existing `new(...)` constructor syntax.
- Follow `very_good_analysis` as configured in `analysis_options.yaml`, including public API documentation; keep `flutter analyze` at zero issues.
- Run `dart format` on changed Dart files.

## Visual language
- Follow `lib/app/palette.dart`: electric blue is the world’s main neon and the UI/world accent; hot pink means “pink hurts.”
- Make hazards hot pink and visibly hazardous; retain shape and motion cues as well as color. Keep enemies red-orange, friendly characters warm white, and targets gold.

## Tests and verification
- Add or update tests for every gameplay rule or behavior changed, including relevant edge cases. Keep core gameplay logic directly testable without Flutter dependencies.
- Use deterministic seeds when testing randomness, generation, or complete runs. Preserve coverage of safe paths and long-run behavior.
- Run `flutter analyze` and `flutter test` before considering a change complete.

```bash
flutter analyze
flutter test
```