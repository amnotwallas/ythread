import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_dock.dart';
import 'strand_flow.dart';
import 'strand_arrive.dart';
import 'strand_snail_path.dart';
import 'strand_row.dart';
import 'strand_style.dart';
import 'strand_task.dart';
import 'strand_thread.dart';

/// Answers one question: what do I do now? The dock below carries the action,
/// and the rest of the day waits further down the thread.
class StrandToday extends StatefulWidget {
  const StrandToday({super.key});

  @override
  State<StrandToday> createState() => _StrandTodayState();
}

class _StrandTodayState extends State<StrandToday> {
  VoidCallback? _seen;
  bool _opened = false;
  bool _undo = false;
  Timer? _hide;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final undo = SampleScope.of(context).undo;
    if (identical(undo, _seen)) {
      _opened = true;
      return;
    }
    _seen = undo;
    // Opening the app again is too late to offer it.
    _undo = undo != null && _opened;
    _hide?.cancel();
    // It may go away because the list of steps can always undo a step too.
    if (_undo && !MediaQuery.accessibleNavigationOf(context)) {
      _hide = Timer(const Duration(seconds: 6), () {
        setState(() => _undo = false);
      });
    }
    _opened = true;
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
    final next = s.busy ? null : s.next;
    final rest = [
      for (final item in s.all(Section.today))
        if (item != next) item,
    ];
    // The row after the first one shows its top half, so that the day is seen
    // to go on. The room is the same whatever fills it, or the snail would move.
    final room = StrandRow.height(context) * 1.65;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0, box.maxHeight - room),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OnThread(
                            child: SizedBox(
                              height: ((box.maxHeight - 560) * .25).clamp(
                                0,
                                40,
                              ),
                            ),
                          ),
                          if (s.busy) _step(s) else _rest(s),
                          // Measured from the bottom, so the snail stays on the
                          // same ground whatever the step above it says.
                          Expanded(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: SnailPath.minHeight,
                              ),
                              child: _path(s, goesOn: next ?? rest.firstOrNull),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (next != null) _suggestion(s, next, rest.firstOrNull),
                  for (final (i, item) in rest.indexed)
                    StrandRow(
                      item,
                      key: ObjectKey(item),
                      lag: Arrive.detour,
                      when: item.time == null ? null : context.hour(item.time!),
                      before: i == 0 ? next : rest[i - 1],
                      after: rest.elementAtOrNull(i + 1),
                      last: i == rest.length - 1,
                      onTap: () => _open(item),
                    ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: MediaQuery.paddingOf(context).bottom - StrandDock.above,
        ),
      ],
    );
  }

  /// Starting it brings it up here, so the page goes back to its top.
  void _open(AgendaItem item) => openStrandTask(
    context,
    item,
    openToday: () {
      final scroll = PrimaryScrollController.of(context);
      if (scroll.hasClients) scroll.jumpTo(0);
    },
  );

  /// Another task is another path, so the snail does not walk back over it.
  Widget _path(SampleState s, {required AgendaItem? goesOn}) =>
      AnimatedSwitcher(
        duration: motion(context, Motion.swap),
        layoutBuilder: (current, previous) =>
            Stack(fit: StackFit.expand, children: [...previous, ?current]),
        child: SnailPath(
          key: ValueKey(s.current),
          awake: s.running,
          progress: s.progress,
          step: s.undo,
          more: s.steps.length - s.current.stepsDone > 1,
          goesOn: goesOn != null,
        ),
      );

  Widget _step(SampleState s) {
    final c = StrandColors.of(context);
    final title = context.tr(s.taskTitle);
    final label = s.steps.length > 1
        ? context.tr('{0}, {1} of {2}', [
            title,
            s.currentIndex + 1,
            s.steps.length,
          ])
        : s.taskTitle == s.nextStep
        ? null
        : title;
    return OnThread(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Says where you are and what is next. All of it opens the task.
          Semantics(
            button: true,
            child: InkWell(
              onTap: () => _open(s.current),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hang, 10, edge, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          label,
                          style: strandType(17, weight: 600, color: c.thread),
                        ),
                      ),
                    TextSwap(
                      context.tr(s.nextStep),
                      style: strandType(
                        32,
                        weight: 660,
                        height: 1.2,
                        spacing: -.2,
                      ),
                    ),
                    if (s.note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          context.tr(s.note),
                          style: strandType(17, color: c.quiet),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(hang, 0, edge, 0),
            child: Wrap(
              spacing: 20,
              children: [
                _Chip('I’m stuck', () => showStrandUnstuck(context)),
                _undoButton(s),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Between one task and the next.
  Widget _rest(SampleState s) => OnThread(
    padding: const EdgeInsets.only(top: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: s.finished,
          child: InkWell(
            onTap: s.finished ? () => _open(s.current) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(hang, 10, edge, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (s.finished)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        context.tr('Finished'),
                        style: strandType(
                          17,
                          weight: 600,
                          color: StrandColors.of(context).thread,
                        ),
                      ),
                    ),
                  Text(
                    context.tr(
                      s.finished ? s.taskTitle : 'Nothing in progress',
                    ),
                    style: strandType(
                      32,
                      weight: 660,
                      height: 1.2,
                      spacing: -.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: hang),
          child: Align(alignment: Alignment.centerLeft, child: _undoButton(s)),
        ),
      ],
    ),
  );

  Widget _undoButton(SampleState s) => Visibility(
    visible: _undo,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: StrandTextButton(
      label: context.tr('Undo'),
      color: StrandColors.of(context).thread,
      align: Alignment.centerLeft,
      onTap: () => s.undo?.call(),
    ),
  );

  static const _line = 52.0;

  /// One thing to go on with, when nothing is in progress.
  Widget _suggestion(SampleState s, AgendaItem next, AgendaItem? after) {
    final c = StrandColors.of(context);
    return OnThread(
      lag: Arrive.detour,
      above: Strand.ahead,
      below: after == null ? Strand.none : Strand.ahead,
      knot: next.timed ? Knot.time : Knot.ahead,
      knotY: _line / 2,
      seed: next.seed,
      after: StrandRow.seed(after),
      padding: const EdgeInsets.fromLTRB(hang, 0, edge, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _line),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    next.timed
                        ? context.tr('Next, at {0}', [context.hour(next.time!)])
                        : context.tr('Next'),
                    style: strandType(16.5, weight: 520, color: c.quiet),
                  ),
                ),
                // Above the title, so it stays put while someone looks
                // through titles of different lengths.
                if (s.waiting.length > 1)
                  StrandTextButton(
                    label: context.tr('Choose another'),
                    color: c.thread,
                    align: Alignment.centerRight,
                    onTap: () => s.update(() => s.nextIndex++),
                  ),
              ],
            ),
          ),
          TextSwap(
            context.tr(next.title),
            style: strandType(22, weight: 640, height: 1.25),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: c.wash,
        foregroundColor: c.thread,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: strandType(16.5, weight: 620, height: 1.25),
      ),
      child: Text(context.tr(label)),
    );
  }
}
