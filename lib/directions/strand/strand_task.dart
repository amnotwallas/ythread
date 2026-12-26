import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_style.dart';
import 'strand_thread.dart';
import 'strand_when.dart';
import 'strand_words.dart';

/// Opens [item]. If it is started there, [openToday] shows it.
Future<void> openStrandTask(
  BuildContext context,
  AgendaItem item, {
  required VoidCallback openToday,
}) async {
  final started = await strandPush<bool>(context, StrandTask(item));
  if (started ?? false) openToday();
}

/// Everything about one thing to do. Whatever it says is changed where it is
/// written, and what is missing offers to be filled in.
class StrandTask extends StatelessWidget {
  const StrandTask(this.item, {super.key});
  final AgendaItem item;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final pad = MediaQuery.viewPaddingOf(context);
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final steps = item.steps;
    final begun = (steps.firstOrNull?.done ?? false)
        ? Strand.done
        : Strand.ahead;
    final here = s.busy && item == s.current;

    void close([VoidCallback? then]) {
      Navigator.of(context).pop();
      then?.call();
    }

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnThread(
            from: pad.top + 6,
            padding: EdgeInsets.fromLTRB(hang, pad.top + 8, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(item.section == Section.ideas ? 'Idea' : 'Task'),
                    style: strandType(17, weight: 560),
                  ),
                ),
                StrandIconButton(
                  icon: Icon(PIcon.close(context)),
                  label: context.tr('Close'),
                  onTap: close,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                OnThread(
                  above: begun,
                  below: begun,
                  padding: const EdgeInsets.fromLTRB(hang, 16, edge, 4),
                  child: StrandWords(
                    context.tr(item.title),
                    label: 'Name',
                    style: strandType(
                      30,
                      weight: 660,
                      height: 1.2,
                      spacing: -.2,
                    ),
                    onChanged: (text) {
                      if (text.isEmpty) return;
                      s.update(() => item.title = text);
                    },
                  ),
                ),
                _When(item, strand: begun),
                OnThread(
                  above: begun,
                  below: begun,
                  after: steps.firstOrNull?.text,
                  padding: const EdgeInsets.fromLTRB(hang, 0, edge, 8),
                  child: StrandWords(
                    context.tr(item.note),
                    label: 'Add a note',
                    hint: true,
                    style: strandType(17, weight: 480, color: c.ink),
                    onChanged: (text) => s.update(() => item.note = text),
                  ),
                ),
                for (final (i, step) in steps.indexed)
                  _StepRow(item, i, key: ObjectKey(step)),
                // Keyed, or the row above it would take its place and its cursor.
                _AddStep(item, key: const ValueKey('add')),
              ],
            ),
          ),
          // Leaves the room to the words while someone writes.
          if (!typing)
            Padding(
              padding: EdgeInsets.fromLTRB(edge, 0, edge, pad.bottom + 10),
              child: Column(
                children: [
                  if (item.done)
                    StrandButton(
                      label: context.tr('Mark as not done'),
                      onTap: () => s.setDone(item, false),
                    )
                  else if (here && s.running)
                    StrandButton(
                      label: context.tr('Back to Today'),
                      onTap: () => Navigator.of(context).pop(true),
                    )
                  else
                    StrandButton(
                      label: context.tr(here ? 'Resume' : 'Start'),
                      icon: PIcon.play(context),
                      onTap: () {
                        here ? s.start() : s.begin(item);
                        Navigator.of(context).pop(true);
                      },
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (item.done)
                        const SizedBox()
                      else
                        Flexible(
                          child: StrandTextButton(
                            label: context.tr('Already done'),
                            onTap: () => close(() => s.setDone(item, true)),
                          ),
                        ),
                      Flexible(
                        child: StrandTextButton(
                          label: context.tr('Delete'),
                          color: c.quiet,
                          onTap: () => close(() => s.remove(item)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _When extends StatelessWidget {
  const _When(this.item, {required this.strand});
  final AgendaItem item;
  final Strand strand;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final idea = item.section == Section.ideas;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () {
          FocusScope.of(context).unfocus();
          showStrandWhen(context, item);
        },
        child: OnThread(
          above: strand,
          below: strand,
          knot: item.time == null ? Knot.none : Knot.time,
          knotY: 12 + MediaQuery.textScalerOf(context).scale(17) * .7,
          padding: const EdgeInsets.fromLTRB(hang, 12, edge, 12),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              switch (item.day) {
                null => context.tr(idea ? 'Add a date' : 'Someday'),
                final day => context.dayAndHour(day, item.time),
              },
              style: strandType(
                17,
                weight: 520,
                color: idea ? c.thread : c.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Its loop marks it as done; its words can be changed. Left empty, it goes.
class _StepRow extends StatelessWidget {
  const _StepRow(this.item, this.index, {super.key});
  final AgendaItem item;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final steps = item.steps;
    final step = steps[index];
    final before = index == 0 ? null : steps[index - 1];
    return Stack(
      children: [
        OnThread(
          above: (before ?? step).done ? Strand.done : Strand.ahead,
          below: step.done ? Strand.done : Strand.ahead,
          knot: step.done ? Knot.done : Knot.ahead,
          knotY: StrandAddStep.middle(context),
          seed: step.text,
          before: before?.text,
          after: steps.elementAtOrNull(index + 1)?.text,
          child: StrandWords(
            context.tr(step.text),
            label: 'Step',
            style: StrandAddStep.type(step.done ? c.quiet : c.ink),
            onLeft: (text) {
              if (text.isEmpty) return s.removeStep(item, step);
              if (text == context.tr(step.text)) return;
              s.update(() => step.text = text);
            },
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: hang - 4,
          child: Semantics(
            checked: step.done,
            label: context.tr(step.text),
            child: InkWell(onTap: () => s.toggle(item, step)),
          ),
        ),
      ],
    );
  }
}

/// Always there, so writing several steps needs nothing but the keyboard.
class _AddStep extends StatelessWidget {
  const _AddStep(this.item, {super.key});
  final AgendaItem item;

  @override
  Widget build(BuildContext context) {
    final last = item.steps.lastOrNull;
    return OnThread(
      above: last?.done ?? false ? Strand.done : Strand.ahead,
      below: Strand.none,
      knotY: StrandAddStep.middle(context),
      before: last?.text,
      child: StrandAddStep(
        onAdd: (text) => SampleScope.of(context).addStep(item, text),
      ),
    );
  }
}
