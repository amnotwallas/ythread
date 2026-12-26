import 'package:flutter/material.dart';

/// In-memory sample data for the design prototypes.
///
/// Nothing here is persisted and none of it is meant to survive into the real
/// implementation: it only lets the screens react to taps.
class SampleStep {
  SampleStep(this.text, {this.done = false});
  final String text;
  bool done;
}

enum AgendaSection { today, upcoming, someday }

class AgendaItem {
  AgendaItem(
    this.title,
    this.section, {
    this.when,
    this.detail,
    this.important = false,
    this.note = '',
    List<SampleStep>? steps,
    this.smaller = const [
      'Get out what you need, nothing else',
      'Do it for two minutes, then decide',
      'Do only the first half',
    ],
  }) : steps = steps ?? [SampleStep(title)];

  final String title;
  AgendaSection section;
  String? when;
  final String? detail;
  final bool important;
  final String note;
  final List<SampleStep> steps;

  /// Small first steps offered by "I'm stuck". Editable offline templates in
  /// the real app.
  final List<String> smaller;
  bool done = false;

  /// Has an hour, not only a day.
  bool get timed => when?.startsWith(RegExp(r'\d')) ?? false;
}

class Capture {
  Capture(this.text, this.turn);
  final String text;

  /// Counts up as they come in.
  final int turn;
}

class SampleState extends ChangeNotifier {
  final String date = 'Saturday 26 December';

  final List<AgendaItem> agenda = [
    AgendaItem(
      'Renew passport',
      AgendaSection.today,
      note: 'The office only takes card payments.',
      steps: [
        SampleStep('Check which documents are needed', done: true),
        SampleStep('Find the old passport in the blue folder'),
        SampleStep('Take a photo against the white wall'),
        SampleStep('Book the appointment'),
      ],
      smaller: const [
        'Stand up and walk to the shelf',
        'Take down the blue folder, nothing else',
        'Look for two minutes, then decide',
      ],
    ),
    AgendaItem(
      'Send the invoice to Marta',
      AgendaSection.today,
      when: '17:00',
      important: true,
    ),
    AgendaItem(
      'Water the balcony plants',
      AgendaSection.today,
      detail: 'Every 3 days',
    ),
    AgendaItem('Confirm the dentist', AgendaSection.upcoming, when: 'Tomorrow'),
    AgendaItem(
      'Pay rent',
      AgendaSection.upcoming,
      when: 'Fri 1 Jan',
      detail: 'Every month',
      important: true,
    ),
    AgendaItem(
      'Slides for the project review',
      AgendaSection.upcoming,
      when: 'Tue 5 Jan',
      detail: '4 steps',
    ),
    AgendaItem('Learn to sharpen kitchen knives', AgendaSection.someday),
    AgendaItem(
      'Sort the photo archive',
      AgendaSection.someday,
      detail: '2 steps',
    ),
    AgendaItem('Fix the squeaky door', AgendaSection.someday),
  ];

  /// The latest first.
  final List<Capture> captures = [
    Capture('Is the car insurance due this month?', 2),
    Capture('Reply to Ana about Saturday', 1),
    Capture('Buy printer paper', 0),
  ];

  /// Low-effort suggestions cycled through by overwhelmed mode.
  final List<(String, String)> easyPicks = [
    ('Water the balcony plants', 'About 5 minutes. Nothing to prepare.'),
    ('Confirm the dentist', 'One short call.'),
    ('Fix the squeaky door', 'The oil is already in the kitchen.'),
  ];

  ThemeMode themeMode = ThemeMode.system;

  /// Null follows the device.
  Locale? locale;
  bool running = false;
  bool stepOnLockScreen = false;
  bool stepOnWidget = true;
  bool reminders = true;
  int pickIndex = 0;
  int nextIndex = 0;
  int keptNow = 0;
  int _captured = 3;
  String? smallerStep;

  /// Takes back the last completed step.
  VoidCallback? undo;

  late AgendaItem current = agenda.first;
  String get taskTitle => current.title;
  String get note => current.note;
  List<SampleStep> get steps => current.steps;

  int get currentIndex {
    final i = steps.indexWhere((s) => !s.done);
    return i < 0 ? steps.length - 1 : i;
  }

  bool get finished => steps.every((s) => s.done);
  String get nextStep => smallerStep ?? steps[currentIndex].text;

  /// The next thing today that has an hour.
  AgendaItem? get timed => waiting
      .where((a) => a.timed && a.section == AgendaSection.today)
      .firstOrNull;

  List<AgendaItem> get waiting => [
    for (final hour in [true, false])
      ...agenda.where((a) => a.timed == hour && !a.done && a != current),
  ];

  /// One suggestion after a task is finished.
  AgendaItem? get next =>
      waiting.isEmpty ? null : waiting[nextIndex % waiting.length];

  (AgendaItem, String)? get pick {
    final open = [
      for (final (title, why) in easyPicks)
        for (final item in waiting)
          if (item.title == title) (item, why),
    ];
    return open.isEmpty ? null : open[pickIndex % open.length];
  }

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void start() => update(() => running = true);
  void pause() => update(() => running = false);

  void begin(AgendaItem item) => update(() {
    if (item != current) {
      // The thread shows the order things were done in, so what starts now
      // goes right after what was finished.
      agenda.remove(item);
      agenda.insert(agenda.indexOf(current) + (current.done ? 1 : 0), item);
      item.section = AgendaSection.today;
      current = item;
    }
    smallerStep = null;
    undo = null;
    nextIndex = 0;
    running = true;
  });

  void completeStep() => update(() {
    final smaller = smallerStep, step = steps[currentIndex];
    if (smaller != null) {
      smallerStep = null;
    } else {
      step.done = true;
    }
    _settle();
    undo = () => update(() {
      smallerStep = smaller;
      if (smaller == null) step.done = false;
      _settle();
      running = true;
      undo = null;
    });
  });

  void toggle(SampleStep step) => update(() {
    step.done = !step.done;
    smallerStep = null;
    undo = null;
    _settle();
  });

  void setDone(AgendaItem item, bool done) {
    // The task in progress is done when its steps are.
    if (item == current) return toggle(item.steps.last);
    update(() {
      item.done = done;
      if (!done && item.steps.every((s) => s.done)) {
        item.steps.last.done = false;
      }
    });
  }

  void move(AgendaItem item, AgendaSection to, {String? when}) => update(
    () => item
      ..section = to
      ..when = when,
  );

  /// Each of these takes a thought out of the inbox and returns the way back.
  VoidCallback makeTask(Capture thought) {
    final item = AgendaItem(thought.text, AgendaSection.someday);
    return _sort(
      thought,
      () => agenda.add(item),
      undo: () => agenda.remove(item),
    );
  }

  VoidCallback makeStep(Capture thought) {
    final to = steps, step = SampleStep(thought.text);
    return _sort(thought, () => to.add(step), undo: () => to.remove(step));
  }

  VoidCallback letGo(Capture thought) => _sort(thought, () {}, undo: () {});

  VoidCallback _sort(
    Capture thought,
    VoidCallback change, {
    required VoidCallback undo,
  }) {
    update(() {
      captures.remove(thought);
      change();
    });
    return () => update(() {
      undo();
      captures
        ..add(thought)
        ..sort((a, b) => b.turn - a.turn);
    });
  }

  void _settle() {
    current.done = finished;
    if (finished) running = false;
  }

  /// Replaces the sample task with the step written at the end of the welcome.
  void beginWith(String step) {
    agenda[0] = AgendaItem(
      'My first task',
      AgendaSection.today,
      steps: [SampleStep(step)],
    );
    current = agenda[0];
    begin(current);
  }

  void capture(String text) => update(() {
    captures.insert(0, Capture(text, _captured++));
    keptNow++;
  });
}

class SampleScope extends InheritedNotifier<SampleState> {
  const SampleScope({
    super.key,
    required SampleState state,
    required super.child,
  }) : super(notifier: state);

  static SampleState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SampleScope>()!.notifier!;
}
