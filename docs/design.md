# Design

## Principles

- The largest element is the next step, not a timer or a list.
- Capturing a thought never hides the step you are on.
- No streaks, scores or mandatory timers.

## The thread

The thread is the path of the snail. Behind it is the trail it left, which is what you have done; ahead is loose thread it has not reached. It runs down the left of every screen and its form carries the state, with the same meaning everywhere:

| Form | Meaning |
| --- | --- |
| Taut | Done |
| Snail, or its shell in a list | Where you are |
| Thick | The step you are on, on screens without the snail |
| Loose, with a loop | Still ahead |
| Knot | A task or step that is done: its loop pulled tight |
| Clock | Something today that has an hour |
| Ball | Tasks without a date, wound up out of the way |
| Loose end, in amber | A captured thought |
| Slack loop | The time you were away |
| Tangle with one strand pulled free | Overwhelmed mode |

- No two loops are alike, but a task always keeps its own. The shape means nothing by itself.
- Only overwhelmed mode shows a tangle. Everywhere else the thread can be followed at a glance, so that opening the app never looks like a problem.
- It moves only in answer to something: a loop tightens, the ball unwinds, the snail walks on.

The line needs care in right-to-left layouts and very long lists. Home-screen widgets are too small for it, so they show only the step and its actions.

Type is Atkinson Hyperlegible Next, made for the Braille Institute to keep similar letters distinguishable.

## Today

Today answers one question: what do I do now? It shows the step, its note, a way out if you are stuck and the next thing with an hour. Everything else is one tap away.

- "2 of 4" replaces the list of steps. Tapping it opens the list, where any step can be marked or unmarked.
- "I'm stuck" is the only way out. It offers smaller steps, or switching to an easier task.
- The snail stands on the thread, as far along as the steps that are done. The stretch is the same for any number of steps, so a long task moves it a little at a time.
- When a step is done it walks on, slowly, and its trail grows. The next step shows at once; nobody has to wait for it. It goes back only when a step is undone or added, never for being late.
- Paused, it sleeps in its shell, right where you left it. Running, it is out with its head up.
- It answers a touch, once. Asleep, it puts its head out and goes back to sleep; awake, it draws into its shell and comes out again. It starts nothing and rewards nothing, and with reduced motion it changes place without moving.
- It keeps the same ground whatever the step says. On short screens, or with large text, Today scrolls and the main action stays in view.
- A finished task leaves one suggestion, not a list.
- "Step done" takes the place of Resume, so a tap right after another is ignored, and a finished step can be undone.

## Agenda

One list, in three parts: Today, Upcoming and Someday.

- A row says what and when, nothing else. How often it repeats and whether it is important are in its sheet.
- Tapping a row opens the task, where it can be started, marked as done or moved. Nothing is marked by a tap on the list. The task in progress leads to Today.
- A task that starts goes to the front of Today, after what was finished, so the list keeps the order of the path.
- Someday stays wound up until it is opened.

## Inbox

The thoughts that were set aside, the latest first, each on a loose end of the thread.

- A row is the thought and nothing else. When it was captured does not help to decide.
- Loose ends take turns at a few shapes, so two in a row never look alike. None has a loop, because a loop is a task.
- Tapping a row opens three choices: make it a task, which leaves it in Someday, add it to the task in progress, by name, or let it go.
- A sorted thought keeps its row, with a way to undo it, until the next visit. Its end becomes a loop if it is now a task, or is drawn in if it was let go. The rest of the list does not move.

## The bottom piece

One floating piece holds the active step, the three places (Today, Agenda, Inbox) and the button that sets a thought aside.

- Everything keeps its position in the three places, so capturing never needs a search. Settings does without the piece.
- On Today the step is already in large type, so its row becomes the main action: Resume, Step done with a pause beside it, or Start.
- That action stays the strongest. Capture is a softer amber plus, the colour of every branch.
- It has the same shape on Android and iOS.
- The places have icons of our own, in the thread's round stroke: the shell for Today, the thread and its knots for Agenda, and a branch for Inbox, whose tip swells once when a thought is kept. It shows no number: waiting thoughts are normal, not urgent. The settings gear matches them.

## Going from one place to another

Today, Agenda and Inbox are three stretches of one thread, so the thread stays and only what hangs from it changes.

- The top of the thread and the settings button never move. Only the title changes.
- What was there leaves before the next thing comes in, so two texts are never read together. The new one can be read and touched after 200 ms.
- The rest of the thread comes down from the part that stayed and forms its loops or branches on the way.
- Between Today and Agenda the shell goes back along its own trail and up the thread to its task, or down again. It travels only when both ends are in view.
- Another tap wins at once. With reduced motion the change is immediate.
- Each place is found as it was left. Tapping the one you are in goes back to its top.

## The snail

Snails take their time. The head is a y and the shell is a wound thread. The launcher icon is the snail alone; in the name, the word rides on its back. Files are in [logo](logo), with a simpler drawing for sizes up to 48 px.

It is drawn in two ways. Where the app introduces itself (icon, loading, welcome) it is the logo. Where it keeps you company (Today, Agenda) it has the same shell and a body of its own, with a tail, a foot and two horns. The two are never on screen at once.

## Loading

The system launch screen already shows the shell, asleep, so there is no empty moment. The snail looks out and rises. On the first launch it then stretches while its name lands on its back, and the same body becomes the welcome; a tap goes straight there. After that the loading only wakes the snail, in about a second, and Today opens.

It shows only when the app really starts. Coming back from the background returns to the same screen as it was.

The welcome appears once. It counts as seen on reaching Today, by either way out; closing the app before that shows it again. That is the only thing the prototype keeps: an empty file on the device, left out of backups.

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
