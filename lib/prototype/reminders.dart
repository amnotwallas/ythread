import 'dart:convert';

import 'package:flutter/services.dart';

import 'sample_state.dart';
import 'strings.dart';

/// The phone's own notifications and alarms, one for each reminder to come.
const remindersChannel = MethodChannel('dev.wallas.ythread/reminders');

Future<bool> _answer(String method) async {
  try {
    return await remindersChannel.invokeMethod<bool>(method) ?? false;
  } on Exception {
    return false;
  }
}

Future<bool> remindersAllowed() => _answer('allowed');

/// The system only asks the first time. After that it answers by itself.
Future<bool> askForReminders() => _answer('ask');

Future<void> openReminderSettings() async {
  try {
    await remindersChannel.invokeMethod<void>('openSettings');
  } on Exception {
    // The row stays, to try again.
  }
}

/// Takes the place of everything scheduled before with [plan].
Future<void> scheduleReminders(String plan) async {
  try {
    await remindersChannel.invokeMethod<void>('schedule', plan);
  } on Exception {
    // The next change or visit sends all of it again.
  }
}

/// Calls [open] when someone taps a reminder, also the one that started the app,
/// and [later] when one is put off from its notification.
Future<void> onReminders({
  required void Function(String id) open,
  required Future<void> Function() later,
}) async {
  Future<void> take() async {
    try {
      final id = await remindersChannel.invokeMethod<String>('takeOpened');
      if (id != null) open(id);
    } on Exception {
      // The app still opens, on Today.
    }
  }

  remindersChannel.setMethodCallHandler(
    (call) async => switch (call.method) {
      'opened' => await take(),
      'later' => await later(),
      _ => null,
    },
  );
  await take();
}

/// When each reminder that was put off comes again. The phone has already set
/// it, because the app may have been closed.
Future<Map<String, DateTime>> takePutOff() async {
  try {
    final later = await remindersChannel.invokeMapMethod<String, String>(
      'takeLater',
    );
    return {
      for (final MapEntry(:key, :value) in (later ?? const {}).entries)
        key: DateTime.parse(value),
    };
  } on Exception {
    return const {};
  }
}

/// What the phone has to know, in the words of [language].
String reminderPlan(SampleState s, String language) {
  String words(String en) => translate(en, language);

  Map<String, Object?> say(AgendaItem item) {
    final now = item == s.current && s.busy;
    final begun = now || item.stepsDone > 0;
    final step = now && (item.steps.isNotEmpty || s.smallerStep != null)
        ? s.nextStep
        : item.steps.where((step) => !step.done).firstOrNull?.text;
    return {
      // Asleep in its shell where someone stopped, as it is on Today.
      'awake': !begun,
      if (s.taskInNotifications) ...{
        'title': words(item.title),
        if (step != null)
          'body': words(begun ? 'You left off at: {0}' : 'First step: {0}')
              .replaceFirst('{0}', words(step)),
      } else
        // A locked phone can be read by anyone.
        'title': words(
          begun ? 'Your task is where you left it' : 'A task is waiting',
        ),
    };
  }

  return jsonEncode({
    'channel': words('Reminders'),
    'button': words('In an hour'),
    'coming': [
      for (final item in s.coming)
        {
          'id': item.id,
          'year': item.remindAt.year,
          'month': item.remindAt.month,
          'day': item.remindAt.day,
          'hour': item.remindAt.hour,
          'minute': item.remindAt.minute,
          ...say(item),
        },
    ],
    // Theirs stay where they are, on screen or about to be.
    'arrived': [for (final r in s.came) r.item.id],
  });
}
