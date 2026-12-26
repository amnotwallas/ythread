# yThread

Your thread, your pace.

yThread is a local-first app for Android and iOS that helps you start tasks, set distracting thoughts aside, and resume exactly where you left off. Its snail takes its time and always carries its place with it.

**Status: design prototype.** The screens run on sample data in English and Spanish. Nothing is saved yet, and there are no notifications or home-screen widgets.

## Run it

Requires Flutter 3.47 or later.

```bash
flutter run
```

The app opens as on a first launch. To open one screen directly, pass its name:

```bash
flutter run --route /focus
```

### Debug flag

`ALL_SCREENS` adds a list of every screen to the end of Settings. It is `false` unless you turn it on, in any build mode:

```bash
flutter run --dart-define=ALL_SCREENS=true
```

```bash
flutter test
```

Design decisions are in [docs/design.md](docs/design.md).

## Font

Atkinson Hyperlegible Next is bundled under the SIL Open Font License 1.1. Its licence is in `assets/fonts`.
