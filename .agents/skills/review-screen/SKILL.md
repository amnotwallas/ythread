---
name: review-screen
description: Visual review of yThread on the Android emulator and the iOS simulator. Use after any change to what is on screen (layout, copy, color, icons, motion), before committing it, and when asked to review, critique, check or screenshot a screen, even if only one platform or theme is mentioned.
---

# Review a screen

`flutter test` already covers overflow at four sizes, both languages, both platform styles, missing translations, tap targets and contrast. This review is for what a test cannot judge: whether the screen is clear, calm and still needed.

## Run it

Run the app on both platforms with sample data and the list of all screens:

```bash
flutter run -d <device-id> --dart-define=SAMPLE_DATA=true --dart-define=ALL_SCREENS=true
```

The list is at the end of Settings. `--route /<name>` opens one screen directly; the names are in `lib/prototype/review_home.dart`. Sample data is never saved, so nothing written here is kept.

`flutter devices` and `flutter emulators` show what is available. Other work may be using a booted simulator, so pick one by id and change only that one.

## What to look at

Every changed screen, and any screen that shares a widget with it, on both platforms:

| Case | Android (`adb`) | iOS (`xcrun simctl ui <id>`) |
| --- | --- | --- |
| Dark, then light | `shell cmd uimode night yes` / `no` | `appearance dark` / `light` |
| Enlarged text | `shell settings put system font_scale 1.6` | `content_size accessibility-medium` |
| Reduced motion | `shell settings put global transition_animation_scale 0` | Settings app > Accessibility > Motion > Reduce Motion |

Read each setting before changing it and put it back afterwards. `adb` is in `<Android SDK>/platform-tools` and is often not on the path.

Change the language in the app's own Settings and look again in Spanish, which runs longer.

Flutter reports Reduce Motion on iOS as `accessibilityFeatures.reduceMotion`, not as `disableAnimations`. A test that fakes `disableAnimations` passes either way, so only the simulator shows whether iOS is respected. Watch something move: go between Today and Agenda, or finish a step.

## Judge it

Go through the interface rules in `AGENTS.md` against what is on screen, not against the code. Then:

1. Name at least one thing to remove, or say why nothing can go.
2. Ask what someone tired and distracted would do first. If it is not the main action, something is too loud.
3. Check that nothing moves under the finger when content appears or leaves.
4. Check that each state reads without its color.

## Report

Say what was looked at (screens, platforms, themes, languages), what is wrong or could go, and what was not checked: physical devices, screen readers, and any case skipped. Keep screenshots outside the repository.
