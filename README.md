# yThread

![A pencil drawing on cream paper. A tangle of thread on the left, next to notes that read buy milk and reply to Ana, comes loose and reaches a snail that carries the name yThread on its back. Behind the snail the thread is green and has three knots: start, set aside, come back.](docs/readme/banner.jpg)

**Your thread, your pace.** yThread helps you start a task, set distracting thoughts aside and come back to where you left off. It is designed with ADHD in mind, for days when the hard part is not the task but getting into it.

**Start one step → Set the rest aside → Come back to your place**

<p align="center">
  <img src="https://img.shields.io/badge/Android_+_iOS-1C6A4A?style=flat-square" alt="Android and iOS" />
  <img src="https://img.shields.io/badge/Flutter-3.47+-34363F?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.47 or later" />
  <img src="https://img.shields.io/badge/English_+_Espa%C3%B1ol-34363F?style=flat-square" alt="English and Spanish" />
  <img src="https://img.shields.io/badge/Internet-not_used-34363F?style=flat-square" alt="Does not use the internet" />
  <img src="https://img.shields.io/badge/Status-prototype-D98A2B?style=flat-square" alt="Status: prototype" />
  <img src="https://img.shields.io/badge/License-MIT-D98A2B?style=flat-square" alt="MIT license" />
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/app-dark.png">
  <img src="docs/readme/app-light.png" alt="Four screens of yThread. Today, with one step in large type and a snail on a thread. A sheet to write down buy milk without leaving the step. Three smaller steps for when you are stuck. A tangle with one strand pulled free and a single easy task.">
</picture>

> [!IMPORTANT]
> yThread is a design prototype. What you write is saved on your phone and reminders notify you, but there is no way to export it yet, and it is left out of the phone's backups.

## When it helps

| What happens | What yThread does |
| --- | --- |
| **You don't know where to start** | Today shows one step in large type. The rest of the day waits further down. |
| **The step feels too big** | *I'm stuck* offers something smaller, like standing up and walking to the shelf. |
| **Something else crosses your mind** | The **+** keeps it in one line, and your step stays where it was. |
| **You got distracted** | The snail is asleep right where you stopped. *Resume* wakes it up. |
| **Everything is too much** | One strand comes out of the tangle: a single easy task, and nothing else on the screen. |

## Why a snail

Because it takes its time and always carries its place with it.

It walks along a thread that is your day. The thread is green where the snail has passed and gray ahead, a loop is something still to do, and a finished task is a knot behind you. The snail moves forward when you finish a step. It never goes back for being late.

## What you won't find

- **No streaks, points or scores.** A bad day leaves no mark.
- **No timers you have to beat.** Nothing starts by itself.
- **No account, ads or statistics.** What you write stays on your phone, and the app does not use the internet.

yThread is a tool for getting things done, not a medical treatment.

## Where it is going

| Try it today | Still to come |
| --- | --- |
| Today, Agenda and Reminders | Home-screen widgets |
| Tasks with a note, steps, a day and an hour | Exporting and importing a copy |
| Reminders that notify you at that hour | Tasks that repeat |
| Smaller steps and easy tasks when you are stuck | |
| A short tutorial you do by using the app | |
| Light and dark, enlarged text, reduced motion | |

## Try it

With Flutter 3.47 or later and a phone, emulator or simulator:

```bash
flutter run
```

The app starts empty, like it would for anyone. To see it with a day already in it:

```bash
flutter run --dart-define=SAMPLE_DATA=true
```

<details>
<summary>More for development</summary>

Open one screen directly. `/task`, `/unstuck` and `/widget` need the sample data.

```bash
flutter run --route /agenda
```

Add a list of every screen to the end of Settings:

```bash
flutter run --dart-define=ALL_SCREENS=true --dart-define=SAMPLE_DATA=true
```

Run the tests:

```bash
flutter test
```

The welcome shows once. Reinstall the app or open `/first-launch` to see it again.

</details>

## How it is designed

One main action per screen, no more text than someone needs, and nothing that moves under your finger. [The design notes](docs/design.md) explain each decision, and [AGENTS.md](AGENTS.md) has the rules for working on it.

## License

yThread is released under the [MIT license](LICENSE). Its text is set in Atkinson Hyperlegible Next, made by the Braille Institute to be easy to read, which comes under the [SIL Open Font License 1.1](assets/fonts/atkinson_hyperlegible_next/OFL.txt).
