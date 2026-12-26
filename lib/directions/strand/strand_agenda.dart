import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_flow.dart';
import 'strand_shell.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

/// Everything there is to do, along one thread. A row says what and when;
/// tapping it opens the rest.
class StrandAgenda extends StatefulWidget {
  const StrandAgenda({super.key, required this.openToday});
  final VoidCallback openToday;

  @override
  State<StrandAgenda> createState() => _StrandAgendaState();
}

class _StrandAgendaState extends State<StrandAgenda> {
  /// Tasks without a date stay wound up until someone asks for them.
  bool _someday = false;

  Future<void> _open(AgendaItem item) async {
    final choice = await strandSheet<VoidCallback>(
      context,
      _TaskSheet(item, openToday: widget.openToday),
    );
    choice?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
    List<AgendaItem> all(AgendaSection section) => [
      for (final item in s.agenda)
        if (item.section == section) item,
    ];
    final today = all(AgendaSection.today);
    final upcoming = all(AgendaSection.upcoming);
    final someday = all(AgendaSection.someday);

    bool active(AgendaItem item) => item == s.current && !item.done;
    // Only a loop hangs to the side, and what is next to it follows.
    String? loop(AgendaItem? item) =>
        item == null || active(item) || (item.timed && !item.done)
        ? null
        : item.title;

    List<Widget> rows(List<AgendaItem> items, {int reached = -1}) => [
      for (final (i, item) in items.indexed)
        _Row(
          item,
          above: i <= reached ? Strand.done : Strand.ahead,
          below: i < reached ? Strand.done : Strand.ahead,
          before: i == 0 ? null : loop(items[i - 1]),
          after: loop(items.elementAtOrNull(i + 1)),
          active: active(item),
          onTap: active(item) ? widget.openToday : () => _open(item),
        ),
    ];

    return Column(
      children: [
        const StrandHeader('Agenda'),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const _Heading('Today', strand: Strand.done),
              ...rows(today, reached: today.indexOf(s.current)),
              if (upcoming.isNotEmpty)
                _Heading(
                  'Upcoming',
                  before: loop(today.lastOrNull),
                  after: loop(upcoming.first),
                ),
              ...rows(upcoming),
              if (someday.isNotEmpty) ...[
                Semantics(
                  button: true,
                  expanded: _someday,
                  child: InkWell(
                    onTap: () => setState(() => _someday = !_someday),
                    child: _Heading(
                      'Someday',
                      open: _someday,
                      before: loop(upcoming.lastOrNull ?? today.lastOrNull),
                      after: loop(someday.first),
                    ),
                  ),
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
              OnThread(
                below: someday.isEmpty || _someday ? Strand.ahead : Strand.none,
                above: Strand.ahead,
                before: loop((_someday ? someday : upcoming).lastOrNull),
                child: SizedBox(
                  height: MediaQuery.paddingOf(context).bottom + 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(
    this.text, {
    this.strand = Strand.ahead,
    this.open,
    this.before,
    this.after,
  });
  final String text;
  final String? before, after;
  final Strand strand;

  /// Null when the section cannot be closed.
  final bool? open;

  @override
  Widget build(BuildContext context) {
    final open = this.open;
    return OnThread(
      above: strand,
      below: open == false ? Strand.none : strand,
      knot: switch (open) {
        null => Knot.none,
        true => Knot.unwound,
        false => Knot.ball,
      },
      knotY: 24 + MediaQuery.textScalerOf(context).scale(22) * .7,
      seed: text,
      before: before,
      after: after,
      padding: const EdgeInsets.fromLTRB(hang, 24, edge, 6),
      child: Row(
        children: [
          Flexible(
            child: Semantics(
              header: true,
              child: Text(context.tr(text), style: strandType(22, weight: 640)),
            ),
          ),
          if (open != null) ...[
            const SizedBox(width: 6),
            AnimatedRotation(
              turns: open ? .5 : 0,
              duration: motion(context, Motion.resize),
              curve: Motion.ease,
              child: Icon(
                PIcon.collapse(context),
                size: 22,
                color: StrandColors.of(context).quiet,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
    this.item, {
    required this.above,
    required this.below,
    required this.before,
    required this.after,
    required this.active,
    required this.onTap,
  });
  final AgendaItem item;
  final Strand above, below;
  final String? before, after;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final when = item.when;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: true,
        checked: item.done,
        child: InkWell(
          onTap: onTap,
          child: OnThread(
            above: above,
            below: below,
            knot: active
                ? Knot.snail
                : item.done
                ? Knot.done
                : item.timed
                ? Knot.time
                : Knot.ahead,
            knotY: 13 + MediaQuery.textScalerOf(context).scale(18) * .675,
            seed: item.title,
            before: before,
            after: after,
            padding: const EdgeInsets.fromLTRB(hang, 13, edge, 13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    context.tr(item.title),
                    style:
                        strandType(
                          18,
                          weight: active ? 660 : 500,
                          height: 1.35,
                          color: item.done ? c.quiet : c.ink,
                        ).copyWith(
                          decoration: item.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                  ),
                ),
                if (when != null) ...[
                  const SizedBox(width: 14),
                  Text(
                    context.tr(when),
                    style: strandType(
                      16,
                      weight: item.timed && !item.done ? 660 : 420,
                      height: 1.35,
                      color: item.timed && !item.done ? c.ink : c.quiet,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the list leaves out about one task, and what can be done with it.
class _TaskSheet extends StatelessWidget {
  const _TaskSheet(this.item, {required this.openToday});
  final AgendaItem item;
  final VoidCallback openToday;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final about = [
      for (final p in [item.when, item.detail, if (item.important) 'Important'])
        if (p != null) context.tr(p),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: 24,
        bottom: MediaQuery.viewPaddingOf(context).bottom + 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    context.tr(item.title),
                    style: strandType(24, weight: 640, height: 1.25),
                  ),
                ),
                if (about.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      [
                        for (final (i, p) in about.indexed)
                          i == 0 ? p : p.toLowerCase(),
                      ].join(', '),
                      style: strandType(17, color: c.quiet),
                    ),
                  ),
              ],
            ),
          ),
          if (!item.done) ...[
            StrandSheetRow('Already done', () => s.setDone(item, true)),
            if (item.section != AgendaSection.today)
              StrandSheetRow(
                'Move to today',
                () => s.move(item, AgendaSection.today),
              ),
            if (item.when != 'Tomorrow')
              StrandSheetRow(
                'Move to tomorrow',
                () => s.move(item, AgendaSection.upcoming, when: 'Tomorrow'),
              ),
            if (item.section != AgendaSection.someday)
              StrandSheetRow(
                'Leave for someday',
                () => s.move(item, AgendaSection.someday),
              ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(edge, 12, edge, 0),
            child: item.done
                ? StrandButton(
                    label: context.tr('Mark as not done'),
                    onTap: () =>
                        Navigator.of(context).pop(() => s.setDone(item, false)),
                  )
                : StrandButton(
                    label: context.tr('Start'),
                    icon: PIcon.play(context),
                    onTap: () => Navigator.of(context).pop(() {
                      s.begin(item);
                      openToday();
                    }),
                  ),
          ),
        ],
      ),
    );
  }
}
