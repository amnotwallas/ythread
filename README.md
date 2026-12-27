# yThread

Your thread, your pace.

yThread is a local-first app for Android and iOS that helps you start tasks, set distracting thoughts aside, and resume exactly where you left off. Its snail takes its time and always carries its place with it.

**Status: design prototype.** In English and Spanish. It starts empty and nothing you write is saved yet, only that you have seen the welcome, and there are no notifications or home-screen widgets.

## Run it

Requires Flutter 3.47 or later.

```bash
flutter run
```

The welcome shows once; reinstall the app or open `/first-launch` to see it again. To open one screen directly, pass its name:

```bash
flutter run --route /agenda
```

### Debug flags

Both are `false` unless you turn them on, in any build mode. `SAMPLE_DATA` fills the app with sample tasks and stops the clock at their afternoon. `/task`, `/unstuck` and `/widget` need it.

```bash
flutter run --dart-define=SAMPLE_DATA=true
```

`ALL_SCREENS` adds a list of every screen to the end of Settings.

```bash
flutter run --dart-define=ALL_SCREENS=true --dart-define=SAMPLE_DATA=true
```

```bash
flutter test
```

Design decisions are in [docs/design.md](docs/design.md).

## Font

Atkinson Hyperlegible Next is bundled under the SIL Open Font License 1.1. Its licence is in `assets/fonts`.
