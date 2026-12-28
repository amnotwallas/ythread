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

/// Calls [open] when someone taps a reminder, also the one that started the app.
Future<void> onReminderOpened(void Function(String id) open) async {
  Future<void> take() async {
    try {
      final id = await remindersChannel.invokeMethod<String>('takeOpened');
      if (id != null) open(id);
    } on Exception {
      // The app still opens, on Today.
    }
  }

  remindersChannel.setMethodCallHandler((call) async {
    if (call.method == 'opened') await take();
  });
  await take();
}

/// What the phone has to know, in the words of [language].
String reminderPlan(SampleState s, String language) {
  String words(String en) => translate(en, language);
  String? step(AgendaItem item) => item == s.current && s.busy
      ? (item.steps.isEmpty && s.smallerStep == null ? null : s.nextStep)
      : item.steps.where((step) => !step.done).firstOrNull?.text;
  return jsonEncode({
    'channel': words('Reminders'),
    'coming': [
      for (final item in s.coming)
        {
          'id': item.id,
          'year': item.at.year,
          'month': item.at.month,
          'day': item.at.day,
          'hour': item.at.hour,
          'minute': item.at.minute,
          // What is written only shows on a locked phone if asked to.
          if (s.stepOnLockScreen) ...{
            'title': words(item.title),
            if (step(item) case final text?) 'body': words(text),
          } else
            'title': words('A task is waiting'),
        },
    ],
    // Theirs stay where they are, on screen or about to be.
    'arrived': [for (final r in s.came) r.item.id],
  });
}
