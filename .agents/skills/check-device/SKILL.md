---
name: check-device
description: Check yThread's own Kotlin and Swift on an Android emulator and an iOS simulator - saving, reminders, notifications and backup exclusion. Use after touching android/, ios/, lib/prototype/reminders.dart, saved.dart or welcomed.dart, the way tasks are encoded or restored, or when a reminder or saved task misbehaves. flutter test cannot catch these.
---

# Check on a device

The tests stand in for the phone with fake method channels, so no line of Kotlin or Swift runs in `flutter test`. A green run says nothing about this code.

Expected behaviour is in `docs/design.md`, under "Reminders" and "What is kept".

## Before starting

- Run without `SAMPLE_DATA`. With it nothing is saved and no reminder is planned.
- Write made-up tasks. If the app on a device already holds real ones, do not uninstall it, clear its data or print its files without asking.
- Use a simulator or emulator nobody else is using, and pick it by id.

## Android

Install and open it without leaving `flutter run` attached:

```bash
flutter build apk --debug
```

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

```bash
adb shell am start -n dev.wallas.ythread/.MainActivity
```

Quitting `flutter run` force-stops the app, and Android drops the alarms of a force-stopped app. To test a reminder with the app closed, swipe it away from the recent apps.

```bash
adb shell dumpsys alarm | grep -A3 dev.wallas.ythread
```

```bash
adb shell run-as dev.wallas.ythread ls no_backup
```

## iOS

```bash
flutter run -d <id>
```

Saved files are in the app's Application Support folder:

```bash
ls "$(xcrun simctl get_app_container <id> dev.wallas.ythread data)/Library/Application Support"
```

`xattr` on each file should list `com.apple.metadata:com_apple_backup_excludeItem`.

The simulator follows the Mac's clock and does not list pending notifications, so set the nearest hour the app offers and wait for it.

## What to check

Pick what the change can affect, and do it on both platforms.

| Area | Check |
| --- | --- |
| Permission | Allowed. Refused, then allowed from the phone's settings and back to the app. |
| Arrival | With the app open, in the background and closed. Title, first step or "left off at", and the snail awake or asleep. |
| Tap | Opens its task, from a closed app and a running one. |
| "In an hour" | The notification goes, the alarm moves an hour and the hour of the task does not change. Also with the app closed. |
| Private | With the task kept out of notifications, no task or step text shows. |
| Gone | A finished or deleted task takes its reminder with it. |
| Restart | Alarms are still there after a reboot, an app update or a clock change. |
| Saving | Close and reopen: the step is where it was, paused. |
| Unreadable file | A broken `tasks.json` is moved to `tasks.unreadable.json`, not written over. |
| Backups | Every saved file is under `no_backup` on Android and excluded on iOS. |

A change to what is saved also has to read what the previous version wrote: install the old build, write something, then install the new one over it.

## Report

Say which checks ran on which platform and system version, and which did not. A simulator cannot show delivery under battery saving, a real locked screen or a real backup: list them as not checked on a physical device.
