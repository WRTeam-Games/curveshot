# How AI and JetBrains tools helped build CurveShot

This is our write-up for the Best AI-Powered Workflow Story bonus prize: how JetBrains IDEs and AI tools sped up building CurveShot, and the problems they helped solve. Every claim here should be something we actually did; anything still to be written is marked `[placeholder]`.

## The project in one paragraph

CurveShot is a one-button neon arcade game for an event booth: tap to flip gravity and curve a bullet through an endless corridor, hit the robots, spare the civilians, dodge anything pink, then put your name on a local leaderboard. It is built with Flutter, Dart and the Flame engine, and runs on the web, desktop and phones. See the [README](README.md).

## Our workflow

[placeholder: two or three sentences on how the work was split between you, the IDE and the AI tools. For example: who planned, who wrote which parts, how changes were reviewed, how tests were run.]

## IntelliJ IDEA

What we used it for, with concrete examples:

- [placeholder: project setup with the Flutter and Dart plugins]
- [placeholder: run configurations (the shared one is committed at `.idea/runConfigurations/main_dart.xml`)]
- [placeholder: debugger: a bug you stepped through, what you found]
- [placeholder: inspections and quick fixes alongside `very_good_analysis`]
- [placeholder: refactors (rename, extract widget or method) and where]
- [placeholder: running the test suite and reading failures]

Screenshots or clips: [placeholder: add 2 to 4 images under `media/showcase/` and link them here]

## Junie

[placeholder: if you used Junie, list each task you gave it, in order. For each one: the prompt or goal, what Junie produced, what you kept and what you changed, and roughly how long it took compared with doing it by hand (only if you actually measured it). Commit the `.junie/` folder.]

| Task | What Junie did | What we changed after |
|---|---|---|
| [placeholder] | [placeholder] | [placeholder] |

## Other AI tools we used

So the story is complete and honest, these tools were also part of the build. They are not JetBrains tools and are listed for transparency only:

- **Claude Code (Anthropic)** helped plan milestones, write and test game code, and carry out the blue and pink neon redesign (drawing code, the bullet colour picker, the phone layouts), with every change reviewed and committed by us. [placeholder: confirm or adjust this description]
- **ChatGPT image generation (OpenAI)** made the text-free emblem used for the app icon and title screen, from our own prompt. Everything else in the game is drawn in code. See [CREDITS.md](CREDITS.md).

## Problems the tools helped solve

[placeholder: pick the ones that are true and say how, for example:
- Proving every generated chunk can be beaten (the safe-path generator and its 10,000-chunk test).
- Making friend, enemy and hazard readable at a glance from a few metres away.
- One layout for a booth screen, an upright phone and a sideways phone.]

## What we would do differently

[placeholder]
