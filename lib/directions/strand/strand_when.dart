import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_flow.dart';
import 'strand_style.dart';

/// One of a few answers, for a day or a place.
class StrandChoice extends StatelessWidget {
  const StrandChoice(
    this.label, {
    super.key,
    required this.on,
    required this.onTap,
  });
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Semantics(
      selected: on,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: on ? c.wash : null,
          foregroundColor: on ? c.thread : c.ink,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          // The outline grows inwards and the letters keep their weight, so
          // choosing one never moves the others.
          side: BorderSide(color: on ? c.thread : c.rule, width: on ? 2 : 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: strandType(16, weight: 580, height: 1.2),
        ),
        child: Text(label),
      ),
    );
  }
}

/// A month to pick a day from. Always six weeks tall, so that nothing below it
/// moves from one month to another.
class StrandMonth extends StatefulWidget {
  const StrandMonth({super.key, required this.selected, required this.onPick});
  final DateTime? selected;
  final ValueChanged<DateTime> onPick;

  static const _cell = 48.0;
  static const height = _cell * 7 + 26;

  @override
  State<StrandMonth> createState() => _StrandMonthState();
}

class _StrandMonthState extends State<StrandMonth> {
  late DateTime _month = _start(widget.selected ?? today);

  static const _cell = StrandMonth._cell;

  static DateTime _start(DateTime day) => DateTime(day.year, day.month);

  @override
  void didUpdateWidget(StrandMonth old) {
    super.didUpdateWidget(old);
    final day = widget.selected;
    if (day != null && day != old.selected) _month = _start(day);
  }

  void _turn(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final l = MaterialLocalizations.of(context);
    final first = l.firstDayOfWeekIndex;
    final before = (_month.weekday % 7 - first) % 7;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);

    Widget day(int n) {
      if (n < 1 || n > days) return const SizedBox();
      final day = DateTime(_month.year, _month.month, n);
      final on = day == widget.selected, past = day.isBefore(today);
      return Semantics(
        button: true,
        enabled: !past,
        selected: on,
        label: l.formatFullDate(day),
        excludeSemantics: true,
        child: InkResponse(
          onTap: past ? null : () => widget.onPick(day),
          radius: 24,
          child: Center(
            child: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? c.thread : null,
                border: day == today && !on
                    ? Border.all(color: c.thread, width: 1.5)
                    : null,
              ),
              child: Text(
                '$n',
                style: strandType(
                  17,
                  weight: on ? 700 : 460,
                  height: 1.2,
                  color: on
                      ? c.onThread
                      : past
                      ? c.quiet.withValues(alpha: .6)
                      : c.ink,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // The cells cannot grow, so neither can what is in them.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        children: [
          SizedBox(
            height: _cell,
            child: Row(
              children: [
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.month(_month),
                    style: strandType(18, weight: 640),
                  ),
                ),
                for (final (by, icon, label) in [
                  (-1, Icons.chevron_left_rounded, l.previousMonthTooltip),
                  (1, Icons.chevron_right_rounded, l.nextMonthTooltip),
                ])
                  IconButton(
                    onPressed: by < 0 && !_month.isAfter(_start(today))
                        ? null
                        : () => _turn(by),
                    tooltip: label,
                    iconSize: 26,
                    constraints: const BoxConstraints.tightFor(
                      width: _cell,
                      height: _cell,
                    ),
                    color: c.ink,
                    disabledColor: c.rule,
                    icon: Icon(icon),
                  ),
              ],
            ),
          ),
          ExcludeSemantics(
            child: SizedBox(
              height: 26,
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Text(
                        l.narrowWeekdays[(first + i) % 7],
                        textAlign: TextAlign.center,
                        style: strandType(14, weight: 560, color: c.quiet),
                      ),
                    ),
                ],
              ),
            ),
          ),
          for (var week = 0; week < 6; week++)
            SizedBox(
              height: _cell,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(child: day(week * 7 + i - before + 1)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> showStrandWhen(BuildContext context, AgendaItem item) =>
    strandSheet<void>(context, _WhenSheet(item));

/// The day, the hour if it has one, and whether to say so.
class _WhenSheet extends StatefulWidget {
  const _WhenSheet(this.item);
  final AgendaItem item;

  @override
  State<_WhenSheet> createState() => _WhenSheetState();
}

class _WhenSheetState extends State<_WhenSheet> {
  late DateTime? _day = widget.item.day;
  late TimeOfDay? _time = widget.item.time;
  late bool _remind = widget.item.remind;
  late bool _someday = widget.item.someday;

  /// The hour takes the place of the month, so the sheet keeps its size and
  /// nothing opens on top of it.
  bool _hours = false;

  void _pick(DateTime day) => setState(() {
    _day = day;
    _someday = false;
    _hours = false;
  });

  void _never() => setState(() {
    _day = _time = null;
    _remind = _hours = false;
    _someday = true;
  });

  void _setTime(TimeOfDay time) => setState(() {
    _time = time;
    _day ??= today;
    _someday = false;
  });

  void _openHours() => setState(() {
    _hours = !_hours;
    if (_hours && _time == null) _setTime(const TimeOfDay(hour: 9, minute: 0));
  });

  void _save() {
    SampleScope.of(context).plan(
      widget.item,
      day: _day,
      time: _time,
      remind: _remind,
      someday: _someday,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final label = strandType(17.5, weight: 480, height: 1.3);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: edge),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (name, day) in [
                        ('Today', today),
                        ('Tomorrow', tomorrow),
                      ])
                        StrandChoice(
                          context.tr(name),
                          on: _day == day,
                          onTap: () => _pick(day),
                        ),
                      StrandChoice(
                        context.tr('Someday'),
                        on: _someday,
                        onTap: _never,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SizedBox(
                    height: StrandMonth.height,
                    child: Relay(
                      alignment: Alignment.center,
                      child: _hours
                          ? _Wheel(
                              key: const ValueKey('hours'),
                              time: _time!,
                              onChanged: _setTime,
                              onNone: () => setState(() {
                                _time = null;
                                _remind = _hours = false;
                              }),
                            )
                          : StrandMonth(
                              key: const ValueKey('days'),
                              selected: _day,
                              onPick: _pick,
                            ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  expanded: _hours,
                  child: InkWell(
                    onTap: _openHours,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.fromLTRB(28, 8, 28, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(context.tr('Time'), style: label),
                          ),
                          Text(
                            _time == null
                                ? context.tr('No time')
                                : context.hour(_time!),
                            style: strandType(
                              17.5,
                              weight: _time == null ? 420 : 640,
                              height: 1.3,
                              color: _hours
                                  ? c.thread
                                  : _time == null
                                  ? c.quiet
                                  : c.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                MergeSemantics(
                  child: InkWell(
                    onTap: () => _setRemind(!_remind),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.fromLTRB(28, 2, 24, 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(context.tr('Remind me'), style: label),
                          ),
                          StrandSwitch(value: _remind, onChanged: _setRemind),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            edge,
            10,
            edge,
            MediaQuery.viewPaddingOf(context).bottom + 12,
          ),
          child: StrandButton(label: context.tr('Done'), onTap: _save),
        ),
      ],
    );
  }

  /// A reminder needs an hour to come at.
  void _setRemind(bool on) {
    if (on && _time == null) _setTime(const TimeOfDay(hour: 9, minute: 0));
    setState(() => _remind = on);
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel({
    super.key,
    required this.time,
    required this.onChanged,
    required this.onNone,
  });
  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onChanged;
  final VoidCallback onNone;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: CupertinoTheme(
            data: CupertinoThemeData(
              brightness: Theme.of(context).brightness,
              textTheme: CupertinoTextThemeData(
                dateTimePickerTextStyle: strandType(
                  23,
                  weight: 520,
                  height: 1.2,
                  color: c.ink,
                ),
              ),
            ),
            child: SizedBox(
              height: 220,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                minuteInterval: 5,
                use24hFormat: context.fullDay,
                initialDateTime: DateTime(2026, 1, 1, time.hour, time.minute),
                onDateTimeChanged: (at) =>
                    onChanged(TimeOfDay.fromDateTime(at)),
              ),
            ),
          ),
        ),
        StrandTextButton(
          label: context.tr('No time'),
          color: c.thread,
          onTap: onNone,
        ),
      ],
    );
  }
}
