import 'package:flutter/material.dart';

/// In-memory sample data for the design prototypes.
///
/// Nothing here is persisted and none of it is meant to survive into the real
/// implementation: it only lets both directions react to taps in the same way.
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
    this.active = false,
  });

  final String title;
  final AgendaSection section;
  final String? when;
  final String? detail;
  final bool important;
  final bool active;
  bool done = false;

  /// Importance is always written out, never carried by weight or colour alone.
  String? get detailLine => important
      ? (detail == null ? 'Important' : '$detail, important')
      : detail;
}

class Capture {
  Capture(this.text, this.when);
  final String text;
  final String when;
}

class SampleState extends ChangeNotifier {
  final String date = 'Saturday 26 December';
  String taskTitle = 'Renew passport';
  String note = 'The office only takes card payments.';

  final List<SampleStep> steps = [
    SampleStep('Check which documents are needed', done: true),
    SampleStep('Find the old passport in the blue folder'),
    SampleStep('Take a photo against the white wall'),
    SampleStep('Book the appointment'),
  ];

  final List<AgendaItem> agenda = [
    AgendaItem(
      'Renew passport',
      AgendaSection.today,
      detail: 'Step 2 of 4',
      active: true,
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

  final List<Capture> captures = [
    Capture('Is the car insurance due this month?', '9:38'),
    Capture('Reply to Ana about Saturday', '9:12'),
    Capture('Buy printer paper', 'Yesterday'),
  ];

  /// Small first steps offered by "Get unstuck". Editable offline templates in
  /// the real app.
  final List<String> smallerSteps = [
    'Stand up and walk to the shelf',
    'Take down the blue folder, nothing else',
    'Look for two minutes, then decide',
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
  int keptNow = 0;
  String? smallerStep;

  int get currentIndex {
    final i = steps.indexWhere((s) => !s.done);
    return i < 0 ? steps.length - 1 : i;
  }

  bool get finished => steps.every((s) => s.done);
  String get nextStep => smallerStep ?? steps[currentIndex].text;
  (String, String) get pick => easyPicks[pickIndex % easyPicks.length];

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void start() => update(() => running = true);
  void pause() => update(() => running = false);

  void completeStep() => update(() {
    if (smallerStep != null) {
      smallerStep = null;
      return;
    }
    steps[currentIndex].done = true;
    if (finished) running = false;
  });

  /// Replaces the sample task with the step written at the end of the welcome.
  void beginWith(String step) => update(() {
    taskTitle = 'My first task';
    note = '';
    steps
      ..clear()
      ..add(SampleStep(step));
    smallerSteps
      ..clear()
      ..addAll([
        'Get out what you need, nothing else',
        'Do it for two minutes, then decide',
        'Do only the first half',
      ]);
    agenda
      ..removeWhere((a) => a.active)
      ..insert(0, AgendaItem(taskTitle, AgendaSection.today, active: true));
    smallerStep = null;
    running = true;
  });

  void restart() => update(() {
    for (final s in steps.length > 1 ? steps.skip(1) : steps) {
      s.done = false;
    }
  });

  void capture(String text) => update(() {
    captures.insert(0, Capture(text, 'Just now'));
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
