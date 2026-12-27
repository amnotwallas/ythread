import 'package:flutter/material.dart';

import 'sample_state.dart';
import 'strings.dart';

/// Days and hours as each language and phone writes them.
extension Dates on BuildContext {
  MaterialLocalizations get _l => MaterialLocalizations.of(this);

  static String _capital(String s) => s[0].toUpperCase() + s.substring(1);

  String day(DateTime day) => day == today
      ? tr('Today')
      : day == tomorrow
      ? tr('Tomorrow')
      : _capital(_l.formatMediumDate(day));

  /// The weekday and the day in full. The year goes without saying.
  String date(DateTime day) => _capital(
    _l.formatFullDate(day).replaceFirst(RegExp(r'(,| de) \d{4}$'), ''),
  );

  String month(DateTime month) => _capital(_l.formatMonthYear(month));

  String hour(TimeOfDay time) => _l.formatTimeOfDay(
    time,
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
  );

  /// Whether hours go up to 23 here, as [hour] writes them.
  bool get fullDay =>
      hourFormat(
        of: _l.timeOfDayFormat(
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
        ),
      ) !=
      HourFormat.h;

  String dayAndHour(DateTime day, TimeOfDay? time) =>
      time == null ? this.day(day) : '${this.day(day)}, ${hour(time)}';
}
