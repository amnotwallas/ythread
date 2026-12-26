# Design

## Principles

- The largest element is the next step, not a timer or a list.
- Capturing a thought never hides the step you are on.
- No streaks, scores or mandatory timers.

## The thread

One line sits at a fixed position on the left and its form carries the state:

| Form | Meaning |
| --- | --- |
| Solid | Done, or planned for today |
| Thick | The step you are on |
| Dotted | Still ahead |
| Clock | Something today that has an hour |
| Branch, in amber | A captured thought |
| Slack loop | The time you were away |
| Tangle with one strand pulled free | Overwhelmed mode |

The line needs care in right-to-left layouts and very long lists. Home-screen widgets are too small for it, so they show only the step and its actions.

Type is Atkinson Hyperlegible Next, made for the Braille Institute to keep similar letters distinguishable.

## Today

Today answers one question: what do I do now? It shows the step, its note, a way out if you are stuck and the next thing with an hour. Everything else is one tap away.

- "2 of 4" replaces the list of steps. Tapping it opens the list, where any step can be marked or unmarked.
- "I'm stuck" is the only way out. It offers smaller steps, or switching to an easier task.
- The snail says whether the task is paused or running: asleep in its shell, or looking out.
- It answers a touch, once and slowly. Asleep, it looks around and goes back to sleep; awake, it draws into its shell and comes out again. It nods when a step is done. It never moves by itself, starts nothing and rewards nothing, and it keeps still with reduced motion.
- A finished task leaves one suggestion, not a list.
- "Step done" takes the place of Resume, so a tap right after another is ignored, and a finished step can be undone.

## The bottom piece

One floating piece holds the active step, the three places (Today, Agenda, Inbox) and the button that sets a thought aside.

- Everything keeps its position in the three places, so capturing never needs a search. Settings does without the piece.
- On Today the step is already in large type, so its row becomes the main action: Resume, Step done with a pause beside it, or Start.
- That action stays the strongest. Capture is a softer amber plus, the colour of every branch.
- It has the same shape on Android and iOS.
- The places have icons of our own, in the thread's round stroke: the shell for Today, the thread and its knots for Agenda, and a branch for Inbox, whose tip swells once when a thought is kept. It shows no number: waiting thoughts are normal, not urgent. The settings gear matches them.

## The snail

Snails take their time. The head is a y and the shell is a wound thread. The launcher icon is the snail alone; in the name, the word rides on its back. Files are in [logo](logo), with a simpler drawing for sizes up to 48 px.

## Loading

The system launch screen already shows the shell, asleep, so there is no empty moment. The snail looks out and rises. On the first launch it then stretches while its name lands on its back, and the same body becomes the welcome; a tap goes straight there. After that the loading only wakes the snail, in about a second, and Today opens.

Nothing is saved yet, so the prototype always opens as a first launch.

## Welcome

One snail, stretched over three pages: the head ("One step at a time"), the back ("Set distractions aside") and the shell ("Return to your thread"). It then draws together and sits on the card where the first step is written.

- The language follows the device. It can be changed on every page of the welcome and in Settings. Other languages fall back to English.
- Three marks show which page you are on, and the first one says that the pages can be swiped. If nobody moves, that page leans once towards the next.
- Swipes that start on the system gesture areas, at the bottom and side edges, never turn the page.
- Every page can be skipped, and the back gesture returns to the previous one.

## Accessibility and platform behaviour

- Tests cover every screen at 360 × 640, 412 × 915 and 800 × 1200, and at 1.6× text size, in both languages and under both platform styles.
- Text and button colour pairs meet a 4.5:1 contrast ratio in both themes.
- Main screens are checked for labelled tap targets of at least 48 × 48.
- Custom motion switches off when the system asks for reduced motion. An automated test covers the welcome only.
- Icons for common actions, switches and page transitions follow each platform.

## Not decided yet

- A trademark search for the snail.
