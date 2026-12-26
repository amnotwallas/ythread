# yThread

Your thread, your pace.

yThread is a local-first app for Android and iOS that helps you start tasks, set distracting thoughts aside, and resume exactly where you left off. The lowercase y is you, and a path that branches off and comes back to its thread.

**Status: design review.** This repository currently holds two interactive UI prototypes with sample data. There is no storage, notification or native widget code yet.

## Run the prototypes

Requires Flutter 3.47 or later.

```bash
flutter run
```

The app opens as on a first launch of the chosen direction, Strand. Settings, All screens lists every screen of both directions. To open one screen directly, pass its route, for example `flutter run --route /a/focus`. Direction A lives under `/a`, direction B under `/b`.

```bash
flutter test
```

See [docs/design-review.md](docs/design-review.md) for the research, both directions and screenshots.

## Fonts

Atkinson Hyperlegible Next and Mona Sans are bundled under the SIL Open Font License 1.1. Their licences are in `assets/fonts`.
