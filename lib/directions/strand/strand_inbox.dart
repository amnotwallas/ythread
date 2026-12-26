import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_flow.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

/// The thoughts set aside, as loose ends of the thread. Tapping one opens what
/// can be done with it.
class StrandInbox extends StatefulWidget {
  const StrandInbox({super.key});

  @override
  State<StrandInbox> createState() => _StrandInboxState();
}

/// A thought that was just sorted, and the way back.
typedef _Sorted = ({bool task, VoidCallback undo});

class _StrandInboxState extends State<StrandInbox> {
  /// These keep their row until the next visit, so that nothing moves and they
  /// can be undone.
  final _sorted = <Capture, _Sorted>{};
  bool _here = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final here = TickerMode.valuesOf(context).enabled;
    if (here && !_here) _sorted.clear();
    _here = here;
  }

  Future<void> _open(Capture thought) async {
    final s = SampleScope.of(context);
    void sort(VoidCallback undo, {bool task = true}) =>
        setState(() => _sorted[thought] = (task: task, undo: undo));
    final choice = await strandSheet<VoidCallback>(
      context,
      _ThoughtSheet(
        thought,
        makeTask: () => sort(s.makeTask(thought)),
        makeStep: () => sort(s.makeStep(thought)),
        letGo: () => sort(s.letGo(thought), task: false),
      ),
    );
    if (mounted) choice?.call();
  }

  @override
  Widget build(BuildContext context) {
    final rows = [...SampleScope.of(context).captures, ..._sorted.keys]
      ..sort((a, b) => b.turn - a.turn);
    final first = rows.firstOrNull, last = rows.lastOrNull;
    String? end(Capture? thought) =>
        thought == null ? null : LooseEnd.seed(thought.turn);

    return CustomScrollView(
      slivers: [
        SliverList.list(
          children: [
            OnThread(
              below: Strand.ahead,
              after: end(first),
              child: const SizedBox(height: 18),
            ),
            if (rows.isEmpty) const _Empty(),
            for (final (i, thought) in rows.indexed)
              _Row(
                thought,
                key: ValueKey(thought.turn),
                sorted: _sorted[thought],
                before: end(i == 0 ? null : rows[i - 1]),
                after: end(rows.elementAtOrNull(i + 1)),
                onTap: () => _open(thought),
                onUndo: () => setState(() => _sorted.remove(thought)?.undo()),
              ),
          ],
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: OnThread(
            above: Strand.ahead,
            below: Strand.ahead,
            before: end(last),
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 12),
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => OnThread(
    above: Strand.ahead,
    below: Strand.ahead,
    padding: const EdgeInsets.fromLTRB(hang, 13, edge, 13),
    child: Text(
      context.tr('Nothing set aside'),
      style: strandType(
        18,
        height: 1.35,
        color: StrandColors.of(context).quiet,
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(
    this.thought, {
    super.key,
    required this.sorted,
    required this.before,
    required this.after,
    required this.onTap,
    required this.onUndo,
  });
  final Capture thought;
  final _Sorted? sorted;
  final String? before, after;
  final VoidCallback onTap, onUndo;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final sorted = this.sorted;
    final style = strandType(18, weight: 500, height: 1.35);
    final line = MediaQuery.textScalerOf(context).scale(18) * 1.35;
    final text = context.tr(thought.text);
    final row = OnThread(
      above: Strand.ahead,
      below: Strand.ahead,
      knot: switch (sorted) {
        null => Knot.branch,
        (task: true, undo: _) => Knot.ahead,
        _ => Knot.none,
      },
      knotY: 13 + line / 2,
      seed: thought.text,
      turn: thought.turn,
      before: before,
      after: after,
      padding: const EdgeInsets.fromLTRB(hang, 13, edge, 13),
      // Sorted or not, the row is as tall as the whole thought.
      child: AnimatedOpacity(
        opacity: sorted == null ? 1 : 0,
        duration: motion(context, Motion.swap),
        child: Text(text, style: style),
      ),
    );
    return Stack(
      // The row takes the whole width, not only that of its text.
      fit: StackFit.passthrough,
      children: [
        ExcludeSemantics(
          excluding: sorted != null,
          child: Semantics(
            button: true,
            child: InkWell(onTap: sorted == null ? onTap : null, child: row),
          ),
        ),
        Positioned.fill(
          left: hang,
          right: edge - 12,
          child: LayoutBuilder(
            builder: (context, box) {
              final lines = ((box.maxHeight - 26) / line).round();
              return AnimatedSwitcher(
                duration: motion(context, Motion.swap),
                layoutBuilder: (child, leaving) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...leaving, ?child],
                ),
                child: sorted == null
                    ? const SizedBox.shrink()
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 13),
                              child: Text(
                                text,
                                semanticsLabel: context.tr(
                                  sorted.task
                                      ? '{0}, now a task'
                                      : '{0}, let go',
                                  [text],
                                ),
                                maxLines: lines,
                                overflow: TextOverflow.ellipsis,
                                style: style.copyWith(color: c.quiet),
                              ),
                            ),
                          ),
                          StrandTextButton(
                            label: context.tr('Undo'),
                            color: c.thread,
                            onTap: onUndo,
                          ),
                        ],
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// What can be done with one thought.
class _ThoughtSheet extends StatelessWidget {
  const _ThoughtSheet(
    this.thought, {
    required this.makeTask,
    required this.makeStep,
    required this.letGo,
  });
  final Capture thought;
  final VoidCallback makeTask, makeStep, letGo;

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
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
            child: Semantics(
              header: true,
              child: Text(
                context.tr(thought.text),
                style: strandType(24, weight: 640, height: 1.25),
              ),
            ),
          ),
          if (!s.finished)
            StrandSheetRow(
              'Add to {0}',
              makeStep,
              args: [context.tr(s.taskTitle)],
            ),
          StrandSheetRow('Let it go', letGo),
          Padding(
            padding: const EdgeInsets.fromLTRB(edge, 12, edge, 0),
            child: StrandButton(
              label: context.tr('Make it a task'),
              onTap: () => Navigator.of(context).pop(makeTask),
            ),
          ),
        ],
      ),
    );
  }
}
