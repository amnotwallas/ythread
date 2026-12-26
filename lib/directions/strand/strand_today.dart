import 'dart:async';

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_dock.dart';
import 'strand_flow.dart';
import 'strand_shell.dart';
import 'strand_snail_path.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

/// Answers one question: what do I do now? The dock below carries the action.
class StrandToday extends StatefulWidget {
  const StrandToday({super.key, required this.openAgenda});
  final VoidCallback openAgenda;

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
    // Coming back from another place is too late to offer it again.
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
    return Column(
      children: [
        StrandHeader(s.date),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OnThread(
                        child: SizedBox(
                          height: ((box.maxHeight - 560) * .25).clamp(0, 40),
                        ),
                      ),
                      if (s.finished) _finished(context, s) else _step(s),
                      // Measured from the bottom, so the snail stays on the
                      // same ground whatever the step above it says.
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: SnailPath.minHeight,
                          ),
                          child: _path(s),
                        ),
                      ),
                      _then(context, s),
                    ],
                  ),
                ),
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

  /// Another task is another path, so the snail does not walk back over it.
  Widget _path(SampleState s) => AnimatedSwitcher(
    duration: motion(context, Motion.swap),
    layoutBuilder: (current, previous) =>
        Stack(fit: StackFit.expand, children: [...previous, ?current]),
    child: SnailPath(
      key: ValueKey(s.current),
      awake: s.running,
      progress: s.steps.where((step) => step.done).length / s.steps.length,
      step: s.undo,
      more: s.steps.where((step) => !step.done).length > 1,
      goesOn: s.waiting.isNotEmpty,
    ),
  );

  Widget _step(SampleState s) {
    final c = StrandColors.of(context);
    return OnThread(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.steps.length > 1)
            _StepsRow(
              context.tr('{0}, {1} of {2}', [
                context.tr(s.taskTitle),
                s.currentIndex + 1,
                s.steps.length,
              ]),
            )
          else if (s.taskTitle != s.nextStep)
            _Label(context.tr(s.taskTitle)),
          Semantics(
            button: true,
            child: InkWell(
              onTap: () {
                s.start();
                strandPush(context, const StrandFocus());
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hang, 0, edge, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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

  Widget _finished(BuildContext context, SampleState s) => OnThread(
    padding: const EdgeInsets.only(top: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepsRow(context.tr('Finished')),
        Padding(
          padding: const EdgeInsets.fromLTRB(hang, 0, edge, 12),
          child: Text(
            context.tr(s.taskTitle),
            style: strandType(32, weight: 660, height: 1.2, spacing: -.2),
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

  /// What comes after the snail: the next thing with an hour or, once the task
  /// is finished, one suggestion. Both take the same room, so the snail does
  /// not move when one replaces the other.
  Widget _then(BuildContext context, SampleState s) {
    final next = s.finished ? s.next : s.timed;
    final room = BoxConstraints(
      minHeight: _row + MediaQuery.textScalerOf(context).scale(28) + 24,
    );
    if (next == null) {
      final strand = s.waiting.isEmpty ? Strand.none : Strand.ahead;
      return OnThread(
        above: strand,
        below: strand,
        child: ConstrainedBox(constraints: room),
      );
    }
    return OnThread(
      above: Strand.ahead,
      below: Strand.ahead,
      knot: next.timed ? Knot.time : Knot.ahead,
      knotY: s.finished
          ? _row / 2
          : 14 + MediaQuery.textScalerOf(context).scale(17) * .7,
      seed: next.title,
      padding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: room,
        child: Align(
          alignment: Alignment.topLeft,
          child: s.finished ? _suggestion(s, next) : _timed(next),
        ),
      ),
    );
  }

  static const _row = 52.0;

  Widget _timed(AgendaItem item) => Semantics(
    button: true,
    child: InkWell(
      onTap: widget.openAgenda,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(hang, 14, edge, 14),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${item.when}  ',
                style: strandType(17, weight: 680),
              ),
              TextSpan(text: context.tr(item.title)),
            ],
          ),
          style: strandType(17, weight: 520),
        ),
      ),
    ),
  );

  Widget _suggestion(SampleState s, AgendaItem next) {
    final c = StrandColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(hang, 0, edge, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _row),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    next.timed
                        ? context.tr('Next, at {0}', [next.when!])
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

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(hang, 12, edge, 6),
    child: Text(
      text,
      style: strandType(
        17,
        weight: 600,
        color: StrandColors.of(context).thread,
      ),
    ),
  );
}

/// Says where you are. The whole row opens the list of steps.
class _StepsRow extends StatelessWidget {
  const _StepsRow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => strandSheet<void>(context, const _StepsSheet()),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.fromLTRB(hang, 8, edge, 4),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  text,
                  style: strandType(17, weight: 600, color: c.thread),
                ),
              ),
              const SizedBox(width: 4),
              Icon(PIcon.collapse(context), size: 20, color: c.thread),
            ],
          ),
        ),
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

/// Every step of the task. Tapping one marks it done, or not done after all.
class _StepsSheet extends StatelessWidget {
  const _StepsSheet();

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewPaddingOf(context).bottom + 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnThread(
            padding: const EdgeInsets.fromLTRB(hang, 24, edge, 10),
            child: Semantics(
              header: true,
              child: Text(
                context.tr(s.taskTitle),
                style: strandType(24, weight: 640, height: 1.25),
              ),
            ),
          ),
          for (final (i, step) in s.steps.indexed)
            MergeSemantics(
              child: Semantics(
                button: true,
                enabled: true,
                checked: step.done,
                child: InkWell(
                  onTap: () => s.toggle(step),
                  child: OnThread(
                    above: i == 0 || s.steps[i - 1].done
                        ? Strand.done
                        : Strand.ahead,
                    below: step.done ? Strand.done : Strand.ahead,
                    knot: step.done ? Knot.done : Knot.ahead,
                    knotY: 27,
                    seed: step.text,
                    before: i == 0 ? null : s.steps[i - 1].text,
                    after: s.steps.elementAtOrNull(i + 1)?.text,
                    onSheet: true,
                    padding: const EdgeInsets.fromLTRB(hang, 15, edge, 15),
                    child: Text(
                      context.tr(step.text),
                      style: strandType(
                        18,
                        weight: 520,
                        height: 1.35,
                        color: step.done ? c.quiet : c.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
