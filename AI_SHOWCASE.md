# How AI and JetBrains tools helped build CurveShot

This is our write-up for the Best AI-Powered Workflow Story bonus prize: how Junie, the JetBrains coding agent, and other AI tools helped build CurveShot, and the problems they helped solve. Every task, time and finding below is taken from the actual Junie sessions and the commits on `main`.

## The project in one paragraph

CurveShot is a one-button neon arcade game for an event booth: tap to flip gravity and curve a bullet through an endless corridor, hit the robots, spare the civilians, dodge anything pink, then put your name on a local leaderboard. It is built with Flutter, Dart and the Flame engine, and runs on the web, desktop and phones. See the [README](README.md).

## Our workflow

We plan each change, hand well-scoped jobs to an AI agent, then review every diff ourselves and re-run `dart format`, `flutter analyze` and `flutter test` before committing. Junie, the JetBrains coding agent, does real work in that loop: it wrote the project's agent guidelines, fixed a bug, reviewed our code and fixed what it found. Its commits are labelled in the git history.

## Junie (JetBrains coding agent)

We used **Junie CLI** (version 26.11.4, default model "Junie Lite" through JetBrains AI), run from the project folder on 8 Dec 2026. Each task below is a real change now on `main`.

| # | Task we gave Junie | What Junie did | Time Junie reported | What we did after |
|---|---|---|---|---|
| 1 | Write project guidelines for future Junie sessions | Read the README, analyzer config, tuning, RNG, palette, tests and git log, and wrote [`.junie/guidelines.md`](.junie/guidelines.md) (26 lines): naming, plain-Dart rules, tuning file, no allocations in render, seeded RNG, lints, the "pink hurts" colours, test commands | 0:48 | Read it, kept it as written. Commit `1d73791` |
| 2 | Fix a bug: opening the game screen directly (a refresh on `#/play`) ignored saved settings, so the tutorial came back and the bullet picker forgot the last colour | Traced it to settings being read before the async provider had loaded, made the screen wait (holding the game behind a short loading view), and added a widget test with a slow settings store. While running the full suite it **found a second bug on its own**: the flickering title left a timer running after the screen closed, and it fixed that too | 5:24 | Reviewed the diff, re-ran analyze and the suite (78 tests passing). Commit `8399eed` |
| 3 | Review our neon redesign commits for bugs (review only) | Found two real issues: **P1** new `Color` objects created every frame in the neon drawing code (against our no-allocation rule), and **P2** the bullet colour row in Settings overflowing on 320-360 px phones. Confirmed canvas save/restore pairs were balanced and the new portrait layout was safe | 4:07 | Agreed with both findings |
| 4 | Fix P1 and P2 | Cached the derived neon colours, precomputed the hazard pulse colours, stacked the colour row and the screen header on narrow screens, and added a 320x640 no-overflow widget test | 3:33 | Checked both layouts in the browser at 360 px and 1280 px, re-ran everything (79 tests passing). Commit `0675783` |

What stood out:
- **It found a bug we did not ask about** (the title timer) because it ran the whole test suite, not just its own test.
- **Its review caught a rule we had broken ourselves** (allocations in render paths), with file and line, before it reached the booth.
- **The guidelines file paid off at once**: tasks 2 to 4 all followed `.junie/guidelines.md` (format, zero analyzer issues, tests for every change) without being reminded.

## IntelliJ IDEA

We opened the project in **IntelliJ IDEA 2026.3** with the Dart and Flutter plugins on 8 Dec 2026:
- IntelliJ ran `flutter pub get` and set the project up itself, adding its own folder exclusions to `curveshot.iml` and a shared inspection profile in `.idea/inspectionProfiles/`.
- Its **grammar and spelling inspection** (Problems view) flagged six things in the README. We fixed three (a missing hyphen, a word that is written as one, an over-long sentence) and kept the three British spellings on purpose. Commit `84efb21`.
- From Junie CLI's `/ide` command we installed the **Junie plugin into IntelliJ IDEA**, so Junie can work through the IDE as well as the terminal.

## Other AI tools we used

So the story is complete and honest, these tools were also part of the build. They are not JetBrains tools and are listed for transparency only:

- **Claude Code (Anthropic)** helped plan milestones, write and test game code, and carry out the blue and pink neon redesign (drawing code, the bullet colour picker, the phone layouts). It also drove the Junie sessions above, handing Junie its tasks; Junie did the work in those commits.
- **ChatGPT image generation (OpenAI)** made the text-free emblem used for the app icon and title screen, and the robot, civilian and prop sprites, from our own prompts. We iterated on them in the game (a flat cartoon look did not fit the neon world, an outline-only civilian was too hard to read) before keeping the current ones. See [CREDITS.md](CREDITS.md).

## Problems the tools helped solve

- **A state bug that only shows on the web.** A page refresh on the game screen reset the tutorial and the chosen bullet colour. Junie traced it to reading settings before they had loaded and fixed it with a regression test.
- **Hidden performance cost.** Junie's review found per-frame allocations in the new neon renderer, which add up when every frame is drawn on a phone or a booth laptop.
- **Small phones.** Junie's review found, and then fixed, a Settings layout that overflowed below 360 px.
- **An always-beatable endless level.** The level generator first flies a simulated bullet through each chunk with the real physics, then places obstacles away from that path; a test checks 10,000 generated chunks.

## What we would do differently

- Bring Junie in from the first day, with the guidelines file written first, instead of near the end.
- Use Junie's review on every larger change before merging, not only once.
