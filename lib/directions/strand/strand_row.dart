import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

/// One thing to do, in any list. The whole row opens it.
class StrandRow extends StatelessWidget {
  const StrandRow(
    this.item, {
    super.key,
    this.when,
    this.before,
    this.after,
    this.last = false,
    this.walked = false,
    this.tied = true,
    this.lag = 0,
    required this.onTap,
  });
  final AgendaItem item;
  final String? when;

  /// The rows next to it, which its thread runs into.
  final AgendaItem? before, after;

  /// The thread ends here.
  final bool last;

  /// The snail has been here, so the thread is taut.
  final bool walked;

  /// Whether a finished one has its knot here.
  final bool tied;
  final double lag;
  final VoidCallback onTap;

  static const _pad = 13.0;

  /// Where its knot goes, beside its first line.
  static double middle(BuildContext context) =>
      _pad + MediaQuery.textScalerOf(context).scale(18) * .675;

  static double height(BuildContext context) =>
      _pad * 2 + MediaQuery.textScalerOf(context).scale(18) * 1.35;

  /// What an item does to the thread beside it. A clock leaves it straight.
  static String? seed(AgendaItem? item) => item == null
      ? null
      : item.section == Section.ideas
      ? LooseEnd.seed(item.turn)
      : item.timed && !item.done && !item.removed
      ? null
      : item.seed;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final idea = item.section == Section.ideas;
    final off = item.done || item.removed;
    final row = OnThread(
      lag: lag,
      above: walked ? Strand.done : Strand.ahead,
      below: walked
          ? Strand.done
          : last
          ? Strand.none
          : Strand.ahead,
      knot: item.removed || !tied
          ? Knot.none
          : item.done
          ? Knot.done
          : idea
          ? Knot.branch
          : item.timed
          ? Knot.time
          : Knot.ahead,
      knotY: middle(context),
      seed: item.seed,
      turn: idea ? item.turn : null,
      before: seed(before),
      after: seed(after),
      padding: const EdgeInsets.fromLTRB(hang, _pad, edge - 6, _pad),
      child: Visibility.maintain(
        visible: !item.removed,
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
                      style:
                          strandType(
                            18,
                            weight: 500,
                            height: 1.35,
                            color: off ? c.quiet : c.ink,
                          ).copyWith(
                            decoration: item.done
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                    ),
                  ),
                  if (when case final text?) ...[
                    const SizedBox(width: 14),
                    Text(
                      text,
                      style: strandType(
                        16,
                        weight: item.timed && !off ? 660 : 420,
                        height: 1.35,
                        color: item.timed && !off ? c.ink : c.quiet,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            const StrandOpens(line: 18 * 1.35),
          ],
        ),
      ),
    );
    if (item.removed) return _Removed(item, row: row);
    return MergeSemantics(
      child: Semantics(
        button: true,
        // Not a checkbox: touching it opens the task.
        value: item.done ? context.tr('Already done') : null,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}

/// Keeps the room its row had, so that the list stays still.
class _Removed extends StatelessWidget {
  const _Removed(this.item, {required this.row});
  final AgendaItem item;
  final Widget row;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final line = MediaQuery.textScalerOf(context).scale(18) * 1.35;
    return Stack(
      children: [
        ExcludeSemantics(child: row),
        Positioned.fill(
          left: hang,
          child: LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(item.title),
                    maxLines: math.max(
                      1,
                      ((box.maxHeight - StrandRow._pad * 2) / line).round(),
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: strandType(
                      18,
                      weight: 500,
                      height: 1.35,
                      color: c.quiet,
                    ),
                  ),
                ),
                StrandSmallButton(
                  label: context.tr('Undo'),
                  onTap: () => SampleScope.of(context).restore(item),
                ),
                const SizedBox(width: edge),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The name of a part of a list. With [open] it can be wound up.
class StrandHeading extends StatelessWidget {
  const StrandHeading(
    this.text, {
    super.key,
    this.before,
    this.after,
    this.open,
    this.onTap,
  });
  final String text;
  final String? before, after;
  final bool? open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final open = this.open;
    final heading = OnThread(
      above: Strand.ahead,
      below: open == false ? Strand.none : Strand.ahead,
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
    return onTap == null
        ? heading
        : Semantics(
            button: true,
            expanded: open,
            child: InkWell(onTap: onTap, child: heading),
          );
  }
}

/// A list with nothing in it.
class StrandNothing extends StatelessWidget {
  const StrandNothing({super.key});

  @override
  Widget build(BuildContext context) => OnThread(
    above: Strand.ahead,
    below: Strand.ahead,
    padding: const EdgeInsets.fromLTRB(hang, 31, edge, 13),
    child: Text(
      context.tr('Nothing here'),
      style: strandType(
        18,
        height: 1.35,
        color: StrandColors.of(context).quiet,
      ),
    ),
  );
}
