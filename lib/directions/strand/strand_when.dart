import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/motion.dart';
import '../../prototype/reminders.dart';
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
          foregroundColor: on ? c.mark : c.ink,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          // The outline grows inwards and the letters keep their weight, so
          // choosing one never moves the others.
          side: BorderSide(color: on ? c.mark : c.rule, width: on ? 2 : 1),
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
                color: on ? c.action : null,
                border: day == today && !on
                    ? Border.all(color: c.mark, width: 1.5)
                    : null,
              ),
              child: Text(
                '$n',
                style: strandType(
                  17,
                  weight: on ? 700 : 460,
                  height: 1.2,
                  color: on
                      ? c.onAction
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

class _WhenSheet extends StatefulWidget {
  const _WhenSheet(this.item);
  final AgendaItem item;

  @override
  State<_WhenSheet> createState() => _WhenSheetState();
}

class _WhenSheetState extends State<_WhenSheet> {
  late When _when = (
    day: widget.item.day,
    time: widget.item.time,
    remind: widget.item.remind,
    someday: widget.item.someday,
  );

  void _save() {
    SampleScope.of(context).plan(
      widget.item,
      day: _when.day,
      time: _when.time,
      remind: _when.remind,
      someday: _when.someday,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 20),
          child: StrandWhen(
            _when,
            onChanged: (when) => setState(() => _when = when),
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

typedef When = ({DateTime? day, TimeOfDay? time, bool remind, bool someday});

/// With no day at all, something stays with the ideas.
const When noDay = (day: null, time: null, remind: false, someday: false);

enum _Picker { none, days, hours }

/// The day, the hour if it has one, and whether to say so.
class StrandWhen extends StatefulWidget {
  const StrandWhen(
    this.when, {
    super.key,
    required this.onChanged,
    this.writing,
    this.hours = true,
  });
  final When when;
  final ValueChanged<When> onChanged;

  /// Something is being written above. The month and the hours then wait until
  /// they are asked for, and take turns with the keyboard.
  final FocusNode? writing;

  /// Whether the hour and the reminder show.
  final bool hours;

  @override
  State<StrandWhen> createState() => _StrandWhenState();
}

class _StrandWhenState extends State<StrandWhen> with WidgetsBindingObserver {
  /// The phone does not let the app notify, and was asked.
  bool _blocked = false;

  late final _rest = widget.writing == null ? _Picker.days : _Picker.none;

  /// The hour takes the place of the month, so nothing opens on top.
  late _Picker _picker = _rest;
  final _open = GlobalKey();

  When get _when => widget.when;

  @override
  void initState() {
    super.initState();
    widget.writing?.addListener(_written);
    WidgetsBinding.instance.addObserver(this);
    if (widget.when.remind) _check();
  }

  /// Asked for the first time someone wants a reminder, however they did.
  @override
  void didUpdateWidget(StrandWhen old) {
    super.didUpdateWidget(old);
    if (!old.when.remind && widget.when.remind) _ask();
  }

  /// Back from the phone's settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _blocked) _check(turnOn: true);
  }

  Future<void> _check({bool turnOn = false}) async {
    final allowed = await remindersAllowed();
    if (!mounted) return;
    setState(() => _blocked = !allowed);
    if (allowed && turnOn) _setRemind(true);
  }

  Future<void> _ask() async {
    final allowed = await askForReminders();
    if (!mounted) return;
    setState(() => _blocked = !allowed);
    if (!allowed) _setRemind(false);
  }

  @override
  void dispose() {
    widget.writing?.removeListener(_written);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _written() {
    if (widget.writing!.hasFocus && _picker != _rest) _show(_rest);
  }

  void _show(_Picker picker) {
    if (picker != _rest) FocusScope.of(context).unfocus();
    setState(() => _picker = picker);
  }

  /// On a small screen it may have opened below the edge.
  void _reveal() {
    final open = _open.currentContext;
    if (_picker == _Picker.none || open == null) return;
    Scrollable.ensureVisible(
      open,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: motion(context, Motion.swap),
      curve: Motion.ease,
    );
  }

  void _pick(DateTime day) {
    widget.onChanged((
      day: day,
      time: _when.time,
      remind: _when.remind,
      someday: false,
    ));
    _show(_rest);
  }

  void _noDay({required bool someday}) {
    widget.onChanged((day: null, time: null, remind: false, someday: someday));
    _show(_rest);
  }

  /// An hour without a day means today.
  void _set(TimeOfDay time, {required bool remind}) => widget.onChanged((
    day: _when.day ?? today,
    time: time,
    remind: remind,
    someday: false,
  ));

  void _noTime() {
    widget.onChanged((
      day: _when.day,
      time: null,
      remind: false,
      someday: _when.someday,
    ));
    _show(_rest);
  }

  void _toggleHours() {
    if (_picker == _Picker.hours) return _show(_rest);
    if (_when.time == null) {
      _set(firstHour(_when.day ?? today), remind: false);
    }
    _show(_Picker.hours);
  }

  /// A reminder needs an hour to come at, and one that is still to come.
  void _setRemind(bool on) {
    final day = _when.day ?? today;
    final time = _when.time ?? firstHour(day);
    if (!on) {
      if (_when.time != null) _set(time, remind: false);
    } else if (ahead(day, time)) {
      _set(time, remind: true);
    } else if (_picker != _Picker.hours) {
      // That hour is gone: it shows, so another can be chosen.
      _show(_Picker.hours);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final label = strandType(17.5, weight: 480, height: 1.3);
    final day = _when.day, time = _when.time;
    final writing = widget.writing != null;
    final other = day != null && day != today;
    // While the month is open, another day is what is being answered.
    final asking = writing && _picker == _Picker.days;
    final hours = _picker == _Picker.hours;
    final reminding =
        _when.remind && day != null && time != null && ahead(day, time);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: edge),
          child: Wrap(
            spacing: 6,
            runSpacing: 8,
            children: [
              if (writing)
                StrandChoice(
                  context.tr('Ideas'),
                  on: day == null && !asking,
                  onTap: () => _noDay(someday: false),
                ),
              StrandChoice(
                context.tr('Today'),
                on: day == today && !asking,
                onTap: () => _pick(today),
              ),
              if (writing)
                StrandChoice(
                  other ? context.day(day) : context.tr('Another day'),
                  on: other || asking,
                  onTap: () => _show(_Picker.days),
                )
              else
                StrandChoice(
                  context.tr('Someday'),
                  on: _when.someday,
                  onTap: () => _noDay(someday: true),
                ),
            ],
          ),
        ),
        AnimatedSize(
          duration: motion(context, Motion.resize),
          curve: Motion.ease,
          alignment: Alignment.topCenter,
          onEnd: _reveal,
          child: _picker == _Picker.none
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: SizedBox(
                    key: _open,
                    height: StrandMonth.height,
                    child: Relay(
                      alignment: Alignment.center,
                      child: hours
                          ? _Wheel(
                              key: const ValueKey('hours'),
                              time: time!,
                              onChanged: (time) =>
                                  _set(time, remind: _when.remind),
                              onNone: _noTime,
                            )
                          : StrandMonth(
                              key: const ValueKey('days'),
                              selected: day,
                              onPick: _pick,
                            ),
                    ),
                  ),
                ),
        ),
        if (writing && widget.hours) const SizedBox(height: 8),
        if (widget.hours) ...[
          Semantics(
            button: true,
            expanded: hours,
            child: InkWell(
              onTap: _toggleHours,
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 8),
                child: Row(
                  children: [
                    Expanded(child: Text(context.tr('Time'), style: label)),
                    // Looks like the buttons, but the whole row answers.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: c.wash,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        time == null
                            ? context.tr('No time')
                            : context.hour(time),
                        style: strandType(
                          16.5,
                          weight: 600,
                          height: 1.3,
                          color: c.mark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          MergeSemantics(
            child: Semantics(
              // With a switch, the switch says what the row does.
              button: _blocked ? true : null,
              child: InkWell(
                onTap: _blocked
                    ? openReminderSettings
                    : () => _setRemind(!reminding),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.fromLTRB(28, 2, 24, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(
                            _blocked ? 'Allow notifications' : 'Remind me',
                          ),
                          style: label,
                        ),
                      ),
                      if (_blocked)
                        const StrandOpens(line: 17.5 * 1.3)
                      else
                        StrandSwitch(value: reminding, onChanged: _setRemind),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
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
        StrandSmallButton(label: context.tr('No time'), onTap: onNone),
      ],
    );
  }
}
