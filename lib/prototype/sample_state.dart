import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Debug flag: fills the app with sample tasks and stops the clock at their
/// afternoon. Off unless the app is run or built with
/// `--dart-define=SAMPLE_DATA=true`.
const sampleData = bool.fromEnvironment('SAMPLE_DATA');

class SampleStep {
  SampleStep(this.text, {this.done = false});
  String text;
  bool done;
}

/// A day without its hour, as it is saved.
String _written(DateTime day) => day.toIso8601String().substring(0, 10);
DateTime? _read(Object? day) => day == null ? null : DateTime.parse('$day');

/// In the order they are offered. An idea is something nobody has decided on.
enum Section { ideas, today, upcoming, someday }

/// The sample data takes place on one afternoon.
DateTime? _afternoon;
DateTime get _now => _afternoon ?? DateTime.now();
DateTime get today => DateUtils.dateOnly(_now);
DateTime get tomorrow => DateUtils.addDaysToDate(today, 1);

/// Offered when something has no hour yet: nine, or the next one if it is for
/// today.
TimeOfDay firstHour(DateTime day) => day != today
    ? const TimeOfDay(hour: 9, minute: 0)
    : _now.hour < 23
    ? TimeOfDay(hour: _now.hour + 1, minute: 0)
    : const TimeOfDay(hour: 23, minute: 59);

// Not by adding hours to midnight, which is off when the clocks change.
DateTime _at(DateTime day, TimeOfDay? time) =>
    DateTime(day.year, day.month, day.day, time?.hour ?? 0, time?.minute ?? 0);

/// Still to come, so that there is something to be reminded of.
bool ahead(DateTime day, TimeOfDay time) => _at(day, time).isAfter(_now);

/// Anything there is to do. An idea is the same thing with less filled in, and
/// steps are only for what feels too big.
class AgendaItem {
  AgendaItem(
    this.title, {
    this.day,
    this.time,
    this.remind = false,
    this.someday = false,
    this.note = '',
    this.turn = 0,
    List<SampleStep>? steps,
    this.smaller = const [
      'Get out what you need, nothing else',
      'Do it for two minutes, then decide',
      'Do only the first half',
    ],
    String? id,
    String? seed,
  }) : id = id ?? '${DateTime.now().microsecondsSinceEpoch}-${_made++}',
       seed = seed ?? title,
       steps = steps ?? [];

  factory AgendaItem._fromJson(Map<String, Object?> json) {
    final time = json['time'] as int?;
    return AgendaItem(
        json['title'] as String,
        id: json['id'] as String,
        seed: json['seed'] as String,
        day: _read(json['day']),
        time: time == null
            ? null
            : TimeOfDay(hour: time ~/ 60, minute: time % 60),
        remind: json['remind'] as bool,
        someday: json['someday'] as bool,
        note: json['note'] as String,
        turn: json['turn'] as int,
        steps: [
          for (final [text as String, done as bool]
              in (json['steps'] as List).cast<List<Object?>>())
            SampleStep(text, done: done),
        ],
        smaller: (json['smaller'] as List).cast<String>(),
      )
      ..seen = json['seen'] as bool? ?? false
      ..later = _read(json['later'])
      ..finished = json['done'] as int?
      ..finishedOn = _read(json['doneOn']);
  }

  Map<String, Object?> _toJson() => {
    'id': id,
    'seed': seed,
    'title': title,
    if (day case final day?) 'day': _written(day),
    if (time case final time?) 'time': time.hour * 60 + time.minute,
    'remind': remind,
    'seen': seen,
    if (later case final later?) 'later': later.toIso8601String(),
    'someday': someday,
    'note': note,
    'turn': turn,
    'steps': [
      for (final step in steps) [step.text, step.done],
    ],
    'smaller': smaller,
    if (finished != null) 'done': finished,
    if (finishedOn case final day?) 'doneOn': _written(day),
  };

  /// Stays the same for as long as it exists.
  final String id;
  static int _made = 0;

  String title;

  /// Gives it its own loop, which stays the same when the title changes.
  final String seed;

  DateTime? day;
  TimeOfDay? time;
  bool remind, someday;

  /// When its reminder comes again, if it was put off. The hour of the task
  /// stays what it was.
  DateTime? later;

  /// Its reminder came and was looked at.
  bool seen = false;

  String note;
  final List<SampleStep> steps;

  /// Counts up as ideas come in.
  int turn;

  /// Small first steps offered by "I'm stuck". Editable offline templates in
  /// the real app.
  final List<String> smaller;

  /// Counts up as things are finished.
  int? finished;
  static int _finished = 0;

  /// The day it was finished, after which it is no longer today's.
  DateTime? finishedOn;

  bool get done => finished != null;
  set done(bool done) {
    finished = done ? finished ?? _finished++ : null;
    finishedOn = done ? finishedOn ?? today : null;
  }

  /// Deleted, but still in its row so that it can be brought back.
  bool removed = false;

  Section get section => switch (day) {
    null => someday ? Section.someday : Section.ideas,
    final day => day.isAfter(today) ? Section.upcoming : Section.today,
  };

  /// Has an hour, and it is today. What was left from before has no hurry.
  bool get timed => time != null && day == today;

  DateTime get at => _at(day!, time);

  /// When its reminder comes, or came.
  DateTime get remindAt => later ?? at;

  /// Has a reminder that can still matter.
  bool get reminding =>
      remind && !done && !removed && day != null && time != null;

  int get stepsDone => steps.where((s) => s.done).length;
}

/// A reminder that already came.
class Reminder {
  Reminder(this.item, this.at, {this.seen = false});
  final AgendaItem item;
  final DateTime at;
  bool seen;
}

/// Everything the app holds. [encode] is what is kept between launches.
class SampleState extends ChangeNotifier {
  /// [saved] is what an earlier [encode] returned. The sample data ignores it.
  SampleState({this.sample = sampleData, String? saved}) {
    _afternoon = sample ? DateTime(2026, 12, 26, 16) : null;
    if (!sample && saved != null) restored = _restore(saved);
    _day = today;
  }
  final bool sample;

  /// False when what was saved could not be read.
  bool restored = true;

  /// The day on screen.
  late DateTime _day;

  late final List<AgendaItem> agenda = sample ? _samples() : [];

  static List<AgendaItem> _samples() => [
    AgendaItem(
      'Renew passport',
      day: today,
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
      day: today,
      time: const TimeOfDay(hour: 17, minute: 0),
      remind: true,
    ),
    AgendaItem('Water the balcony plants', day: today),
    AgendaItem('Take out the trash', day: today),
    AgendaItem(
      'Confirm the dentist',
      day: tomorrow,
      time: const TimeOfDay(hour: 10, minute: 0),
      remind: true,
    ),
    AgendaItem(
      'Pay rent',
      day: DateTime(2027),
      time: const TimeOfDay(hour: 9, minute: 0),
      remind: true,
    ),
    AgendaItem(
      'Slides for the project review',
      day: DateTime(2027, 1, 5),
      note: 'Use the office template.',
      steps: [
        SampleStep('Gather this month’s numbers'),
        SampleStep('Write a rough draft'),
        SampleStep('Rehearse it once'),
      ],
    ),
    AgendaItem('Learn to sharpen kitchen knives', someday: true),
    AgendaItem('Sort the photo archive', someday: true),
    AgendaItem('Fix the squeaky door', someday: true),
    AgendaItem('Is the car insurance due this month?', turn: 2),
    AgendaItem('Reply to Ana about Saturday', turn: 1),
    AgendaItem('Buy printer paper'),
  ];

  late final _came = [
    if (sample) ...[
      Reminder(agenda[0], _at(today, const TimeOfDay(hour: 10, minute: 30))),
      Reminder(
        agenda[2],
        _at(today, const TimeOfDay(hour: 9, minute: 0)),
        seen: true,
      ),
    ],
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
  bool taskInNotifications = true;
  bool stepOnWidget = true;
  int _turn = 3;
  String? smallerStep;

  /// Takes back the last completed step.
  VoidCallback? undo;

  /// Before there is anything, a task that is not there.
  late AgendaItem current = sample
      ? agenda.first
      : (AgendaItem('')..removed = true);
  String get taskTitle => current.title;
  String get note => current.note;
  List<SampleStep> get steps => current.steps;

  /// Nobody is on anything: the task was deleted or moved to another day.
  bool get free => current.removed || current.section != Section.today;
  bool get finished => !free && current.done;

  /// There is a step to be on, running or paused.
  bool get busy => !free && !current.done;

  int get currentIndex {
    final i = steps.indexWhere((s) => !s.done);
    return i < 0 ? steps.length - 1 : i;
  }

  String get nextStep =>
      smallerStep ?? (steps.isEmpty ? taskTitle : steps[currentIndex].text);

  /// The share of the task that is done.
  double get progress => free
      ? 0
      : current.done
      ? 1
      : steps.isEmpty
      ? 0
      : current.stepsDone / steps.length;

  static int _byTime(AgendaItem a, AgendaItem b) {
    int minutes(AgendaItem i) =>
        i.time == null ? 24 * 60 : i.time!.hour * 60 + i.time!.minute;
    return minutes(a) - minutes(b);
  }

  /// What a section holds, in the order it is shown. The task in progress is
  /// not in it, because it has a place of its own.
  List<AgendaItem> all(Section section) {
    final items = [
      for (final item in agenda)
        if (item.section == section && (free || item != current)) item,
    ];
    final place = {for (final (i, item) in items.indexed) item: i};
    return items..sort((a, b) {
      final by = switch (section) {
        Section.ideas => b.turn - a.turn,
        Section.today => _byTime(a, b),
        Section.upcoming => a.at.compareTo(b.at),
        Section.someday => 0,
      };
      return by != 0 ? by : place[a]! - place[b]!;
    });
  }

  /// What was finished today, the last one first.
  List<AgendaItem> get behind => [
    for (final item in all(Section.today))
      if (item.done && item.finishedOn == today) item,
  ]..sort((a, b) => b.finished! - a.finished!);

  /// Decided on and not done, what comes first at the front.
  List<AgendaItem> get waiting => [
    for (final section in Section.values.skip(1))
      for (final item in all(section))
        if (!item.done && !item.removed) item,
  ];

  /// One suggestion after a task is finished.
  AgendaItem? get next => waiting.firstOrNull;

  /// What could be done instead, other than what is already suggested.
  List<AgendaItem> get _others => [
    for (final item in waiting)
      if (busy || item != next) item,
  ];

  /// The ones that ask for little, and why.
  List<(AgendaItem, String?)> get easy => [
    for (final (title, why) in easyPicks)
      for (final item in _others)
        if (item.title == title) (item, why),
  ];

  /// What the tangle offers. Without an easy one, any will do.
  List<(AgendaItem, String?)> get picks => switch (easy) {
    [] => [for (final item in _others) (item, null)],
    final easy => easy,
  };

  /// The latest first. They go by themselves once the task is done, so old
  /// ones never pile up.
  List<Reminder> get came => [
    for (final r in _came)
      if (agenda.contains(r.item) && !r.item.done && !r.item.removed) r,
    for (final item in _arrived) Reminder(item, item.remindAt, seen: item.seen),
  ]..sort((a, b) => b.at.compareTo(a.at));

  Iterable<AgendaItem> get _arrived =>
      agenda.where((item) => item.reminding && !item.remindAt.isAfter(_now));

  List<AgendaItem> get coming => [
    for (final item in agenda)
      if (item.reminding && item.remindAt.isAfter(_now)) item,
  ]..sort((a, b) => a.remindAt.compareTo(b.remindAt));

  /// When the screen changes by itself: a reminder comes or the day ends.
  DateTime get nextChange {
    final midnight = DateUtils.addDaysToDate(today, 1);
    final next = coming.firstOrNull?.remindAt;
    return next != null && next.isBefore(midnight) ? next : midnight;
  }

  bool get unseen => came.any((r) => !r.seen);

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  /// Someone goes from one place to another: what was left there can go.
  void leave({required bool reminders}) {
    agenda.removeWhere((item) => item.removed);
    if (!reminders || !unseen) return;
    update(() {
      for (final r in _came) {
        r.seen = true;
      }
      for (final item in _arrived) {
        item.seen = true;
      }
    });
  }

  void start() => update(() => running = true);
  void pause() => update(() => running = false);

  void begin(AgendaItem item) => update(() {
    if (item.section != Section.today) {
      item
        ..day = today
        ..time = null
        ..remind = false
        ..later = null
        ..someday = false;
    }
    current = item;
    smallerStep = null;
    undo = null;
    running = true;
  });

  void completeStep() => update(() {
    final item = current, smaller = smallerStep;
    final step = steps.isEmpty ? null : steps[currentIndex];
    if (smaller != null) {
      smallerStep = null;
    } else if (step != null) {
      step.done = true;
      _settle(item);
    } else {
      item.done = true;
    }
    if (item.done) running = false;
    undo = () => update(() {
      smallerStep = smaller;
      if (smaller == null) {
        step?.done = false;
        item.done = false;
      }
      running = true;
      undo = null;
    });
  });

  /// A task is done when its steps are.
  void _settle(AgendaItem item) {
    item.done = item.steps.isNotEmpty && item.steps.every((s) => s.done);
    _changed(item);
  }

  /// What was said about the step in progress no longer holds.
  void _changed(AgendaItem item) {
    if (item != current) return;
    smallerStep = null;
    undo = null;
    if (!busy) running = false;
  }

  void toggle(AgendaItem item, SampleStep step) => update(() {
    step.done = !step.done;
    _settle(item);
  });

  void addStep(AgendaItem item, String text) => update(() {
    item.steps.add(SampleStep(text));
    _settle(item);
  });

  void removeStep(AgendaItem item, SampleStep step) => update(() {
    item.steps.remove(step);
    _settle(item);
  });

  void setDone(AgendaItem item, bool done) => update(() {
    item.done = done;
    if (!done && item.steps.isNotEmpty && item.steps.every((s) => s.done)) {
      item.steps.last.done = false;
    }
    _changed(item);
  });

  void remove(AgendaItem item) => update(() {
    item.removed = true;
    _changed(item);
  });

  void restore(AgendaItem item) => update(() => item.removed = false);

  void plan(
    AgendaItem item, {
    DateTime? day,
    TimeOfDay? time,
    bool remind = false,
    bool someday = false,
  }) => update(() {
    final moved = day != item.day || time != item.time || remind != item.remind;
    item
      ..day = day
      ..time = time
      ..someday = someday;
    if (moved) {
      item
        ..remind = remind && day != null && time != null && ahead(day, time)
        ..later = null
        ..seen = false;
    }
    _changed(item);
  });

  /// Reminders that were put off from their notification, by task.
  void putOff(Map<String, DateTime> later) => update(() {
    for (final item in agenda) {
      if (later[item.id] case final at? when item.reminding) {
        item
          ..later = at
          ..seen = false;
      }
    }
  });

  /// Starts the step written at the end of the welcome.
  void beginWith(String step) {
    // It takes the place of the sample one.
    if (sample) agenda.removeAt(0);
    agenda.insert(0, AgendaItem(step, day: today));
    begin(agenda[0]);
  }

  AgendaItem? _tutorial;

  /// Adds the tutorial, which is one more task. Asked for again, it goes back
  /// to its beginning.
  AgendaItem teach() {
    if (_tutorial case final old? when !old.done) agenda.remove(old);
    final item = _tutorial = AgendaItem(
      'Get to know yThread',
      day: today,
      steps: [
        SampleStep('Tap “Step done” below'),
        SampleStep('Write something down with the +'),
        SampleStep('See what “I’m stuck” offers'),
      ],
      smaller: const ['Read it again, slowly', 'Just look, nothing else'],
    );
    update(() => agenda.add(item));
    return item;
  }

  /// Without a day it is an idea.
  void capture(AgendaItem item) => update(() {
    final AgendaItem(:day, :time) = item;
    item
      ..turn = _turn++
      // The hour may have gone by while the rest was being written.
      ..remind = item.remind && day != null && time != null && ahead(day, time);
    agenda.add(item);
  });

  /// The clock moved on while nothing else changed.
  void refresh() => update(() {
    if (today == _day) return;
    _day = today;
    _settleDay();
  });

  /// What was finished on an earlier day is not what someone is on.
  void _settleDay() {
    if (current.done && current.finishedOn != today) {
      current = AgendaItem('')..removed = true;
      smallerStep = null;
      undo = null;
    }
  }

  String encode() => jsonEncode({
    'version': 1,
    'turn': _turn,
    if (!current.removed) 'current': current.id,
    'smallerStep': ?smallerStep,
    if (_tutorial case final item?) 'tutorial': item.id,
    'theme': themeMode.name,
    'language': ?locale?.languageCode,
    'taskInNotifications': taskInNotifications,
    'stepOnWidget': stepOnWidget,
    'tasks': [
      for (final item in agenda)
        if (!item.removed) item._toJson(),
    ],
  });

  /// All of it, or nothing.
  bool _restore(String saved) {
    try {
      final json = jsonDecode(saved) as Map<String, Object?>;
      if (json['version'] != 1) return false;
      final tasks = [
        for (final task in json['tasks'] as List)
          AgendaItem._fromJson(task as Map<String, Object?>),
      ];
      final turn = json['turn'] as int;
      final theme = ThemeMode.values.byName(json['theme'] as String);
      final language = json['language'] as String?;
      final inNotifications = json['taskInNotifications'] as bool? ?? true;
      final onWidget = json['stepOnWidget'] as bool;
      AgendaItem? find(Object? id) =>
          tasks.where((item) => item.id == id).firstOrNull;
      agenda.addAll(tasks);
      _turn = turn;
      themeMode = theme;
      locale = language == null ? null : Locale(language);
      taskInNotifications = inNotifications;
      stepOnWidget = onWidget;
      _tutorial = find(json['tutorial']);
      current = find(json['current']) ?? current;
      smallerStep = json['smallerStep'] as String?;
      AgendaItem._finished = tasks.fold(
        AgendaItem._finished,
        (most, item) => math.max(most, (item.finished ?? -1) + 1),
      );
      _settleDay();
      return true;
    } on Object {
      // Whatever is wrong with it, the app has to open.
      return false;
    }
  }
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
