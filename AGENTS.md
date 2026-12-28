# Working on yThread

yThread helps people start a task, set distracting thoughts aside and return to where they left off. Its users may be tired, distracted or overwhelmed. When in doubt, show less.

[docs/design.md](docs/design.md) explains the design. This file says how to work on it.

## Scope

- The app is a design prototype. Saving on the phone and reminder notifications are approved. Do not add native widgets, export and import or other product logic until the maintainer approves that phase.
- It targets Android and iOS from one Flutter codebase. A change is done when it works on both.
- What is written stays on the device and out of its backups.
- Never add accounts, analytics, telemetry, ads, a backend or a required internet connection.
- No streaks, scores, points or mandatory timers.
- Keep dependencies to a minimum. Ask before adding one.

## Interface rules

1. **No colored left borders.** Do not mark cards, rows or notices with a colored edge. The thread is not a border: it is one line per screen and its form shows the state of the steps. Never add it as decoration.
2. **Delete extra text.** Add a line only if someone would get stuck without it. Do not explain what the screen already shows.
3. **Never nest modals.** A sheet does not open another sheet or dialog. If it needs more, close it or use a screen.
4. **Write plain copy.** Short, everyday words. Buttons say what happens. One action has one name everywhere. No blame, no pressure, no cheerleading.
5. **Critique it, then delete more.** Before finishing, look at the running screen and remove at least one thing, or be able to say why nothing can go.
6. **Badges are for exceptions.** Use one only for something unusual that needs attention, never for a normal amount.
7. **No layout shift.** Content does not move under the finger. Reserve space for what may appear, or animate it where nothing else has to move.
8. **Make the full row clickable.** The whole width of a row responds, not only its text or icon.
9. **Study real apps.** Before designing a new pattern, see how two or three established apps solve it. Take the principle, not the look.
10. **Use one skeleton.** Every screen has the same order: header, content along the thread, main action at the bottom. Reuse the existing widgets before writing new ones.

Also:

- One main action per screen. Everything else is quieter.
- Support light and dark themes, reduced motion and enlarged text. Text contrast is at least 4.5:1 and tap targets are at least 48 by 48.
- State is never shown by color alone.

## Language

- Code, comments, documentation and commits are in English.
- The app is in English and Spanish and follows the device. Write interface text in English inside `context.tr(...)` and add the Spanish in `lib/prototype/strings.dart`. Tests fail when a translation is missing.

## Code

- `lib/directions/strand/` holds the screens, `lib/prototype/` the data, saving, reminders and shared helpers, `test/screens_test.dart` the tests.
- Saving and notifications are our own Kotlin and Swift behind method channels, not packages.
- Colors, type and spacing come from `strand_style.dart`, icons from `strand_icons.dart`, motion from `motion.dart`. Do not hard-code new ones in a screen.
- Pass every animation through `motion()` or `reduceMotion()`.
- Comments say why, not what. Remove code and files that are no longer used.

Before each commit:

```bash
dart format lib test
```

```bash
dart analyze
```

```bash
flutter test
```

Look at visual changes on an Android emulator and an iOS simulator, in both themes. Say clearly what was not checked on a physical device.

## Skills

Steps for work that is easy to leave half done are in `.agents/skills/`. Before that work, read its `SKILL.md`.

| When | Skill |
| --- | --- |
| Adding a screen, sheet, control or pattern | [new-screen](.agents/skills/new-screen/SKILL.md) |
| Changing anything on screen | [review-screen](.agents/skills/review-screen/SKILL.md) |
| Touching `android/`, `ios/`, saving or reminders | [check-device](.agents/skills/check-device/SKILL.md) |

## Commits and publishing

- Small commits, each with one purpose and a short subject in the imperative.
- No AI attribution anywhere: no assistant names, co-author trailers or generated-by notices in commits, code, documentation or release notes.
- Keep third-party licenses and notices.
- Never commit secrets, personal data, build output or screenshots taken for review.
- Do not push, open a release or publish without the maintainer's explicit approval.
- Update `docs/design.md` when a design decision changes.
