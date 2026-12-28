---
name: new-screen
description: Design and build a new screen, sheet or interface pattern in yThread. Use before writing code whenever the request adds a place, page, sheet, row type, control or state that the app does not have yet, even if it sounds small or the word "screen" never comes up.
---

# Add a screen

The app stays calm because screens share one skeleton and very few words. Decide what goes in before writing it: removing is harder afterwards.

## Decide

1. Read `docs/design.md`. The decision may already be made, or listed under "Not decided yet". `AGENTS.md` says what needs the maintainer's approval first.
2. See how two or three established apps solve it, and take the principle, not the look. If there is no way to look at them, say so instead of describing them from memory.
3. In a few lines, say what it is for, its one main action, what the thread shows and what was left out. For a new pattern, wait for an answer before building.

It may not need a screen. A row, a line in an existing sheet or nothing at all is often enough.

## Build

Header, content along the thread, main action at the bottom. A sheet never opens another sheet or dialog.

Reuse before writing, from `lib/directions/strand/`:

| Need | Look in |
| --- | --- |
| Places, header | `strand_shell.dart` |
| Thread beside content | `strand_thread.dart` |
| Rows, headings, empty state | `strand_row.dart` |
| Sheets and their rows | `strand_flow.dart` |
| Text written in place | `strand_words.dart` |
| Buttons, switch, color, type, spacing | `strand_style.dart` |
| Day and hour | `strand_when.dart` |

Icons come from `strand_icons.dart`, or `PIcon` in `lib/prototype/platform.dart` for common actions. Motion comes from `lib/prototype/motion.dart`.

## Connect

Several of these lists are kept by hand, so a screen can be left untested without any test failing.

- `strandScreen` in `strand.dart`, so it opens by name.
- `ReviewHome.screens` in `lib/prototype/review_home.dart`. This puts it in the test that fits every screen to each size and language.
- `_initialRoutes` in `lib/app.dart`, if it is normally pushed over Today.
- The tap target list in `test/screens_test.dart`.
- The color pairs in the contrast test, for any new pairing.
- Each new line inside `context.tr(...)`, with its Spanish in `lib/prototype/strings.dart`.

## Finish

Test what it does, record the decision in `docs/design.md`, then use `review-screen`.
