import 'package:flutter/material.dart';

import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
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
      wide: _Threaded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Task(s.taskTitle),
            const SizedBox(height: 2),
            Expanded(child: _Step(s.nextStep, 21, 2)),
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
      small: _Threaded(
        narrow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Step(s.nextStep, 17.5, 4)),
            const _Resume(),
          ],
        ),
      ),
      hidden: const _Threaded(
        narrow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Step('Your next step is ready', 17.5, 4)),
            _Resume(),
          ],
        ),
      ),
    );
  }
}

class _Threaded extends StatelessWidget {
  const _Threaded({required this.child, this.narrow = false});
  final Widget child;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final x = narrow ? 18.0 : 24.0;
    return ColoredBox(
      color: c.ground,
      child: Stack(
        children: [
          Positioned(
            left: x - 3.5,
            top: 0,
            bottom: 0,
            width: 7,
            child: ColoredBox(color: c.thread),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(narrow ? 34 : 46, 14, 14, 14),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _Task extends StatelessWidget {
  const _Task(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: strandType(
      14.5,
      weight: 600,
      height: 1.3,
      color: StrandColors.of(context).thread,
    ),
  );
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
              'Resume',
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
