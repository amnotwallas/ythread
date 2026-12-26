# Design review

**Chosen direction: Strand.** Block stays here for the record. The home-screen widgets no longer carry the green line: at that size it was decoration, not information.

Two directions, both running on Android and iOS with the same sample data and copy, so they can be compared on form alone. Sample data only: nothing is saved, and the widgets shown are in-app previews.

## What the research showed

- **Focus screens are built around a countdown.** Tiimo, Structured, Atoms, Numo, Me+ and Forest all make time the largest element. yThread has no mandatory timer, so the largest element is the next step.
- **To-do widgets are shrunken lists.** Tiimo, Todoist, Structured and Abode all show several rows. yThread's widget shows one step and two actions.
- **Capture usually hides what you were doing.** Most of the note sheets reviewed cover the screen behind them; ElevenReader is a good exception and keeps the source text in view while you type. Both directions keep the current step visible above the keyboard.

## Direction A: Strand

The thread is the interface. One line sits at a fixed position on the left and its form carries the state:

| Form | Meaning |
| --- | --- |
| Solid | Done, or planned for today |
| Thick | The step you are on |
| Dotted | Still ahead |
| Branch, in amber | A captured thought |
| Slack loop | The time you were away |
| Tangle with one strand pulled free | Overwhelmed mode |

Type is Atkinson Hyperlegible Next, made for the Braille Institute to keep similar letters distinguishable. No cards; structure comes from the line. When a step starts or ends the thread is plucked once and comes to rest.

![Strand on Android, light](design/strand-android-light-1.jpg)
![Strand on Android, light](design/strand-android-light-2.jpg)

Dark: [1](design/strand-android-dark-1.jpg), [2](design/strand-android-dark-2.jpg). iOS light: [1](design/strand-ios-light-1.jpg), [2](design/strand-ios-light-2.jpg). iOS dark: [1](design/strand-ios-dark-1.jpg), [2](design/strand-ios-dark-2.jpg).

**Strengths:** the most original of the two and the closest to the name. Shows where you are within a task at a glance.
**Risks:** the line needs care in right-to-left layouts and very long lists. Native widgets are too small for it, so they show only the step and its action.

## Direction B: Block

The active task is one solid object at the bottom of every screen, within thumb reach. Size is attention: a bar in Agenda and Inbox, half the screen in Today, all of it in Focus. Colour is state: deep green is running, pale green is paused, always with a written label too. Captured thoughts are straw-coloured slips, sorted one at a time.

Type is Mona Sans, condensed for steps so that long ones stay large.

![Block on Android, light](design/block-android-light-1.jpg)
![Block on Android, light](design/block-android-light-2.jpg)

Dark: [1](design/block-android-dark-1.jpg), [2](design/block-android-dark-2.jpg). iOS light: [1](design/block-ios-light-1.jpg), [2](design/block-ios-light-2.jpg). iOS dark: [1](design/block-ios-dark-1.jpg), [2](design/block-ios-dark-2.jpg).

**Strengths:** readable from across a desk, the strongest one-handed use, and it translates directly to native widgets.
**Risks:** louder, so less calm. The Agenda has less room, and showing one slip at a time slows down a full inbox.

## Recommendation

Strand, with one thing borrowed from Block: the step placed near the top in Focus, so the keyboard never covers it.

## Logo: the snail

Snails take their time. The head is a y, the shell is a wound thread and the trail is the thread you follow back. The launcher icon is the snail alone; in the name, the word rides on its back. Files are in `design/logo/final`, with a simpler drawing for sizes up to 48 px.

## Loading

The system launch screen already shows the shell, asleep, so there is no empty moment. The snail looks out and rises. On the first launch it then stretches while its name lands on its back, and the same body becomes the welcome; a tap goes straight there. After that the loading only wakes the snail, in about a second, and Today opens. It follows the light or dark theme of the device.

Nothing is saved yet, so the prototype always opens as a first launch. The short version is under Settings, All screens.

## Welcome

The first launch is one snail, stretched over three pages: the head ("One step at a time"), the back ("Set distractions aside") and the shell ("Return to your thread"). It then draws together and sits on the card where the first step is written.

- The language follows the device. It can be changed on every page of the welcome and in Settings. Other languages fall back to English.
- Nothing advances by itself after the opening, every page can be skipped, and the back gesture returns to the previous one.
- With reduced motion the opening is skipped and pages change at once.

## Earlier logo options

![Eight logo options](design/logo/overview.png)

| | Idea |
| --- | --- |
| 1 Detour | A path leaves the thread and comes back to it. |
| 2 Loop | The thread, a pause, the same thread. |
| 3 Ball | Everything on your mind, with one end to pull. |
| 4 Resume | A play symbol drawn with one thread. |
| 5 Snail | Your thread, your pace. Its feelers form a small y. |
| 6 Line | T, h and d hang from one thread. |
| 7 The e | One letter is the thread itself. |
| 8 Long tail | The y becomes the thread under the whole name. |

These were drafts in `design/logo`, in colour and in black. Names use outlines of Atkinson Hyperlegible Next. The process follows the published steps of [logo-design-skill](https://github.com/kaankiziltug/logo-design-skill). No trademark search has been done.

## References

Each reference informed a decision; none was copied. Mobbin's library covers iOS and web, so Android behaviour follows Material 3 instead.

| Reference | What it informed |
| --- | --- |
| [Structured, timeline](https://mobbin.com/screens/1cd0bf62-61a6-495e-a56c-4cda5a7fe49d) (Mobbin) | A vertical line can order a day. Strand uses it for progress, not clock time, and drops the capsules and icons. |
| [Tiimo, focus](https://mobbin.com/screens/7f2d9e4b-1462-4fff-aab5-36c4d1a7fbb4), [Numo, focus](https://mobbin.com/screens/b82d4fcf-e9a5-4baa-bd6d-4cf7d5acf24b), [Structured, focus](https://mobbin.com/screens/f724a5db-76fd-4df5-92e6-88ab2a51ebb9) (Mobbin) | The pattern to leave: timer first, task second. Numo's condensed bold title also informed Block's type. |
| [Saturn Calendar, to-do](https://mobbin.com/screens/043521de-09ef-4a1e-8d7a-26ac43de7701) (Mobbin) | Today, Upcoming and an undated group in one scroll, kept in Strand's Agenda. |
| [Superlist, today](https://mobbin.com/screens/3e9c7d4b-c7cc-4251-bbb3-4aea6b29d40d) (Mobbin) | Rows without cards, one quiet line of detail under each title. |
| [ElevenReader, add a note](https://mobbin.com/screens/3f99ef73-a914-4eba-ac99-3c6e3753f7ac) (Mobbin) | The source stays visible above the note field. |
| [Todoist](https://mobbin.com/screens/e3664e12-9fd4-4240-aca2-522f44003b9e) and [Tiimo](https://mobbin.com/screens/328f199c-2624-429a-aa4f-60ebf1ada74d) widgets (Mobbin) | What to avoid: truncated rows. Both keep an add button on the widget, which yThread also does. |
| [Task card, Adrian](https://www.inspora.design/posts/task-card) (Inspora) | One item at a time with a short row of actions: Block's Inbox. |
| [Project card, Flo](https://www.inspora.design/posts/project-card-component) (Inspora) | A segmented indicator of steps done, not a percentage: Block's step ticks. |
| [teenage engineering](https://styles.refero.design/style/aecf9dda-5cba-4dc7-9e73-59b65d895cdf) (Refero Styles) | Flat surfaces and rationed colour: Strand uses amber only for thoughts. |
| [Amie](https://styles.refero.design/style/29567671-da1e-4f85-ae52-8b611fecc384) (Refero Styles) | A neutral page with colour kept for action. |
| [Drawer / sheet](https://transitions.dev/transitions/drawer-sheet/), [Button press](https://transitions.dev/transitions/button-press-and-hover/), [Text states swap](https://transitions.dev/transitions/text-states-swap/) (Transitions.dev) | Timing: sheets open in 400 ms and close in 250 ms, buttons dip to 0.97 in 80 ms, changing text moves only a few pixels. |

Reviewed without a direct match: [Best Designs on X](https://bestdesignsonx.com/search/Todo+List/), whose to-do results were mostly decorative cards and desktop boards, and [Libraries.dev](https://libraries.dev/), whose effects (liquid metal, glowing borders, orbs) work against a calm interface.

## Accessibility and platform behaviour

- Automated tests cover every screen at 360 × 640, 412 × 915 and 800 × 1200, and at 1.6× text size, under both platform styles.
- Text and button colour pairs meet a 4.5:1 contrast ratio in both themes. The faded wall of pending tasks in Block's overwhelmed mode is deliberately below that and is read out as a single label.
- Main screens are checked for labelled tap targets of at least 48 × 48.
- Custom motion switches off when the system asks for reduced motion. An automated test covers the welcome only.
- Navigation bar, icons, switches, page transitions and title placement follow each platform.

## Not decided yet

- Whether the capture button keeps its small y or gets a symbol of its own.
- A trademark search for the snail.
