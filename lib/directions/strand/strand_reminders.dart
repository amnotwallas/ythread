import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_arrive.dart';
import 'strand_icons.dart';
import 'strand_row.dart';
import 'strand_style.dart';
import 'strand_task.dart';
import 'strand_thread.dart';

/// The reminders that came and the ones that will. Each opens its task.
class StrandReminders extends StatelessWidget {
  const StrandReminders({super.key, required this.openToday});
  final VoidCallback openToday;

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
    final came = s.came, coming = s.coming;
    void open(AgendaItem item) =>
        openStrandTask(context, item, openToday: openToday);
    return CustomScrollView(
      slivers: [
        SliverList.list(
          children: [
            if (came.isEmpty && coming.isEmpty) const StrandNothing(),
            if (came.isNotEmpty) const StrandHeading('Arrived'),
            for (final r in came)
              _Row(
                r.item,
                when: DateUtils.isSameDay(r.at, today)
                    ? context.hour(TimeOfDay.fromDateTime(r.at))
                    : context.dayAndHour(
                        DateUtils.dateOnly(r.at),
                        TimeOfDay.fromDateTime(r.at),
                      ),
                bell: true,
                fresh: !r.seen,
                onTap: () => open(r.item),
              ),
            if (coming.isNotEmpty) const StrandHeading('Coming up'),
            for (final item in coming)
              _Row(
                item,
                when: context.dayAndHour(
                  DateUtils.dateOnly(item.remindAt),
                  TimeOfDay.fromDateTime(item.remindAt),
                ),
                onTap: () => open(item),
              ),
          ],
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: OnThread(
            above: Strand.ahead,
            below: Strand.ahead,
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 12),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
    this.item, {
    required this.when,
    this.bell = false,
    this.fresh = false,
    required this.onTap,
  });
  final AgendaItem item;
  final String when;

  /// It came. [fresh] ones have not been seen.
  final bool bell, fresh;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final middle = 13 + MediaQuery.textScalerOf(context).scale(18) * .675;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              OnThread(
                above: Strand.ahead,
                below: Strand.ahead,
                knot: bell ? Knot.none : Knot.time,
                knotY: middle,
                padding: const EdgeInsets.fromLTRB(hang, 13, edge - 6, 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              context.tr(item.title),
                              style: strandType(
                                18,
                                weight: fresh ? 680 : 500,
                                height: 1.35,
                                color: c.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Flexible(
                            flex: 0,
                            child: Text(
                              when,
                              style: strandType(
                                16,
                                height: 1.35,
                                color: c.quiet,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const StrandOpens(line: 18 * 1.35),
                  ],
                ),
              ),
              if (bell)
                Positioned(
                  left: threadX - 13,
                  top: middle - 13,
                  child: Arrive.fade(
                    context,
                    Container(
                      width: 26,
                      height: 26,
                      color: c.ground,
                      alignment: Alignment.center,
                      child: StrandIcon(
                        StrandGlyph.reminders,
                        size: 23,
                        bold: fresh,
                        color: fresh ? c.ink : c.quiet,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
