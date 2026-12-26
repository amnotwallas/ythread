import 'dart:async';

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_dock.dart';
import 'strand_flow.dart';
import 'strand_shell.dart';
import 'strand_style.dart';
import 'strand_today_snail.dart';

/// Answers one question: what do I do now? The dock below carries the action.
class StrandToday extends StatefulWidget {
  const StrandToday({
    super.key,
    required this.openAgenda,
    required this.onSnail,
  });
  final VoidCallback openAgenda, onSnail;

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
                          height: (box.maxHeight * .09).clamp(4, 56),
                        ),
                      ),
                      if (s.finished)
                        ..._finished(context, s)
                      else
                        ..._step(context, s),
                      const Expanded(child: _Ahead(height: 0)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // Kept free for the snail, so nothing ever passes behind it.
        Stack(
          children: [
            _Ahead(
              height: TodaySnail.height + StrandDock.above,
              child: Align(
                alignment: Alignment.topLeft,
                child: Visibility(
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
                ),
              ),
            ),
            Positioned.fill(
              bottom: StrandDock.above,
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: StrandDock.maxWidth + 2 * StrandDock.side,
                  ),
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.only(
                    right: StrandDock.side + TodaySnail.right,
                  ),
                  // A small answer, not an action, so screen readers skip it.
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: widget.onSnail,
                    child: const SizedBox(
                      width: TodaySnail.width,
                      height: TodaySnail.height,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(
          height: MediaQuery.paddingOf(context).bottom - StrandDock.above,
        ),
      ],
    );
  }

  List<Widget> _step(BuildContext context, SampleState s) {
    final c = StrandColors.of(context);
    final timed = s.timed;
    final many = s.steps.length > 1;
    return [
      OnThread(
        below: Strand.now,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (many)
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
            _Chip('I’m stuck', () => showStrandUnstuck(context)),
          ],
        ),
      ),
      if (timed != null) ...[
        const _Ahead(height: 36),
        Semantics(
          button: true,
          child: InkWell(
            onTap: widget.openAgenda,
            child: OnThread(
              above: Strand.ahead,
              below: Strand.ahead,
              knot: Knot.time,
              knotY: 26,
              padding: const EdgeInsets.fromLTRB(hang, 14, edge, 14),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${timed.when}  ',
                      style: strandType(17, weight: 680),
                    ),
                    TextSpan(text: context.tr(timed.title)),
                  ],
                ),
                style: strandType(17, weight: 520),
              ),
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _finished(BuildContext context, SampleState s) {
    final c = StrandColors.of(context);
    final next = s.next;
    final title = strandType(22, weight: 640, height: 1.25);
    return [
      OnThread(
        knot: Knot.done,
        knotY: 38,
        padding: const EdgeInsets.symmetric(vertical: 14),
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
          ],
        ),
      ),
      if (next != null) ...[
        const _Ahead(height: 36),
        OnThread(
          above: Strand.ahead,
          below: Strand.ahead,
          knot: next.timed ? Knot.time : Knot.ahead,
          knotY: 12,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(hang, 0, edge, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      next.timed
                          ? context.tr('Next, at {0}', [next.when!])
                          : context.tr('Next'),
                      style: strandType(16.5, weight: 520, color: c.quiet),
                    ),
                    // Two lines are kept, so the button under it stays put
                    // while someone looks through the options.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            MediaQuery.textScalerOf(context).scale(22) * 2.5,
                      ),
                      child: TextSwap(context.tr(next.title), style: title),
                    ),
                  ],
                ),
              ),
              if (s.waiting.length > 1)
                _Chip('Choose another', () => s.update(() => s.nextIndex++)),
            ],
          ),
        ),
      ],
    ];
  }
}

/// The thread still to come, with nothing on it.
class _Ahead extends StatelessWidget {
  const _Ahead({required this.height, this.child});
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) => OnThread(
    above: Strand.ahead,
    below: Strand.ahead,
    child: SizedBox(width: double.infinity, height: height, child: child),
  );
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

/// Lined up with the text above it.
class _Chip extends StatelessWidget {
  const _Chip(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(hang, 0, edge, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            backgroundColor: c.wash,
            foregroundColor: c.thread,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: strandType(16.5, weight: 620, height: 1.25),
          ),
          child: Text(context.tr(label)),
        ),
      ),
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
