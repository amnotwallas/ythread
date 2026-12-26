import 'package:flutter/material.dart';

import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import '../../prototype/widget_stage.dart';
import '../../prototype/y_mark.dart';
import 'strand_style.dart';

class StrandWidgetPreview extends StatelessWidget {
  const StrandWidgetPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final s = SampleScope.of(context);
    return WidgetStage(
      wallpaper: dark ? const Color(0xFF26313A) : const Color(0xFF8FA3AE),
      tile: dark ? const Color(0xFF35424C) : const Color(0xFFA9BAC3),
      caption: dark ? const Color(0xFFC6D0D6) : const Color(0xFF10181C),
      wide: _Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Task(
              context.tr(s.taskTitle),
              context.tr('Step {0} of {1}', [
                s.currentIndex + 1,
                s.steps.length,
              ]),
            ),
            const SizedBox(height: 4),
            Expanded(child: _Step(context.tr(s.nextStep), 23, 2)),
            const Row(
              children: [
                Expanded(child: _Resume()),
                SizedBox(width: 8),
                _Branch(),
              ],
            ),
          ],
        ),
      ),
      small: _Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Step(context.tr(s.nextStep), 18.5, 3)),
            const _Resume(),
          ],
        ),
      ),
      hidden: _Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Step(context.tr('Your next step is ready'), 18.5, 3),
            ),
            const _Resume(),
          ],
        ),
      ),
    );
  }
}

/// Type and one action only. The thread needs a whole screen to mean
/// something; at this size it was just a stripe.
class _Surface extends StatelessWidget {
  const _Surface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: StrandColors.of(context).ground,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox.expand(child: child),
    ),
  );
}

class _Task extends StatelessWidget {
  const _Task(this.title, this.progress);
  final String title, progress;
  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: strandType(14.5, weight: 600, height: 1.3, color: c.quiet),
          ),
        ),
        const SizedBox(width: 12),
        Text(progress, style: strandType(14.5, height: 1.3, color: c.quiet)),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.text, this.size, this.lines);
  final String text;
  final double size;
  final int lines;
  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: lines,
    overflow: TextOverflow.ellipsis,
    style: strandType(
      size,
      weight: 640,
      height: 1.2,
      color: StrandColors.of(context).ink,
    ),
  );
}

class _Resume extends StatelessWidget {
  const _Resume();
  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: c.thread,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(PIcon.play(context), size: 20, color: c.onThread),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.tr('Resume'),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: strandType(
                16,
                weight: 640,
                height: 1.1,
                color: c.onThread,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Branch extends StatelessWidget {
  const _Branch();
  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Container(
      width: 56,
      height: 48,
      decoration: BoxDecoration(
        color: c.wash,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: YMark(size: 24, color: c.thread, branchColor: c.branch),
      ),
    );
  }
}
