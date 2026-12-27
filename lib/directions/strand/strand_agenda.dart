import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import 'strand_row.dart';
import 'strand_task.dart';
import 'strand_thread.dart';

/// What is not for today, along one thread: ideas nobody has decided on, what
/// has a date, and what can wait.
class StrandAgenda extends StatefulWidget {
  const StrandAgenda({super.key, required this.openToday});
  final VoidCallback openToday;

  @override
  State<StrandAgenda> createState() => _StrandAgendaState();
}

class _StrandAgendaState extends State<StrandAgenda> {
  /// Tasks without a date stay wound up until someone asks for them.
  bool _someday = false;

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
    final ideas = s.all(Section.ideas);
    final upcoming = s.all(Section.upcoming);
    final someday = s.all(Section.someday);

    List<Widget> rows(List<AgendaItem> items) => [
      for (final (i, item) in items.indexed)
        StrandRow(
          item,
          key: ObjectKey(item),
          when: item.day == null ? null : context.day(item.day!),
          before: i == 0 ? null : items[i - 1],
          after: items.elementAtOrNull(i + 1),
          onTap: () =>
              openStrandTask(context, item, openToday: widget.openToday),
        ),
    ];

    return CustomScrollView(
      slivers: [
        SliverList.list(
          children: [
            if (ideas.isEmpty && upcoming.isEmpty && someday.isEmpty)
              const StrandNothing(),
            if (ideas.isNotEmpty)
              StrandHeading('Ideas', after: StrandRow.seed(ideas.first)),
            ...rows(ideas),
            if (upcoming.isNotEmpty)
              StrandHeading(
                'Upcoming',
                before: StrandRow.seed(ideas.lastOrNull),
                after: StrandRow.seed(upcoming.first),
              ),
            ...rows(upcoming),
            if (someday.isNotEmpty) ...[
              StrandHeading(
                'Someday',
                open: _someday,
                before: StrandRow.seed(upcoming.lastOrNull ?? ideas.lastOrNull),
                after: StrandRow.seed(someday.first),
                onTap: () => setState(() => _someday = !_someday),
              ),
              AnimatedSize(
                duration: motion(context, Motion.resize),
                curve: Motion.ease,
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [if (_someday) ...rows(someday)],
                ),
              ),
            ],
          ],
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: OnThread(
            below: someday.isEmpty || _someday ? Strand.ahead : Strand.none,
            above: Strand.ahead,
            before: StrandRow.seed(
              _someday
                  ? someday.lastOrNull
                  : upcoming.lastOrNull ?? ideas.lastOrNull,
            ),
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 12),
          ),
        ),
      ],
    );
  }
}
