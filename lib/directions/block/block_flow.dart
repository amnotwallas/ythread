import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/announce.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/y_mark.dart';
import 'block_shell.dart';
import 'block_style.dart';

enum BlockOpen { none, capture, unstuck }

/// The block filling the screen. The step sits at the top so it stays visible
/// above the keyboard while a thought is captured.
class BlockFocus extends StatelessWidget {
  const BlockFocus({super.key, required this.onShrink});
  final VoidCallback onShrink;

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final tone = c.tone(s);
    final pad = MediaQuery.viewPaddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        blockEdge,
        pad.top + 8,
        blockEdge,
        pad.bottom + 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.taskTitle,
                  style: blockType(17, weight: 580, color: tone.quiet),
                ),
              ),
              IconButton(
                tooltip: 'Back to Today',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onShrink,
                icon: Icon(PIcon.collapse(context), size: 26, color: tone.ink),
              ),
            ],
          ),
          const SizedBox(height: 10),
          StepTicks(tone: tone),
          const SizedBox(height: 22),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextSwap(
                    s.finished ? 'That was the last step' : s.nextStep,
                    style: blockDisplay(56, color: tone.ink),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    s.finished
                        ? 'Nothing else is waiting on this task.'
                        : s.note,
                    style: blockType(17, color: tone.quiet),
                  ),
                ],
              ),
            ),
          ),
          if (s.keptNow > 0)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: c.slip,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                s.keptNow == 1
                    ? '1 thought kept'
                    : '${s.keptNow} thoughts kept',
                style: blockType(15, weight: 560, color: c.onSlip),
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: BlockButton(
                  label: s.finished ? 'Finish task' : 'Step done',
                  icon: PIcon.check(context),
                  tone: tone,
                  onTap: () {
                    if (s.finished) {
                      s.restart();
                      onShrink();
                    } else {
                      s.completeStep();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              BlockSquare(
                label: 'Capture a thought',
                color: c.slip,
                onTap: () => showBlockCapture(context),
                child: YMark(size: 32, color: c.onSlip),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              BlockTextButton(
                label: 'Pause',
                flush: true,
                color: tone.ink,
                onTap: () {
                  s.pause();
                  onShrink();
                },
              ),
              const SizedBox(width: 28),
              BlockTextButton(
                label: 'I’m stuck',
                flush: true,
                color: tone.ink,
                onTap: () => showBlockUnstuck(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<T?> _sheet<T>(BuildContext context, Color color, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: color,
      barrierColor: Colors.black.withValues(alpha: .18),
      sheetAnimationStyle: AnimationStyle(
        duration: motion(context, Motion.sheetIn),
        reverseDuration: motion(context, Motion.sheetOut),
        curve: Motion.ease,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => BlockTheme(child: child),
    );

Future<void> showBlockCapture(BuildContext context) async {
  final s = SampleScope.of(context);
  final text = await _sheet<String>(
    context,
    BlockColors.of(context).slip,
    const _CaptureSlip(),
  );
  if (text == null || text.trim().isEmpty || !context.mounted) return;
  s.capture(text.trim());
  announceKept(context, s.nextStep);
}

class _CaptureSlip extends StatefulWidget {
  const _CaptureSlip();

  @override
  State<_CaptureSlip> createState() => _CaptureSlipState();
}

class _CaptureSlipState extends State<_CaptureSlip> {
  final field = TextEditingController();

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void save() => Navigator.of(context).pop(field.text);

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final media = MediaQuery.of(context);
    final hint = Color.lerp(c.onSlip, c.slip, .3)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        blockEdge,
        16,
        blockEdge,
        math.max(media.viewInsets.bottom, media.viewPadding.bottom) + 14,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: field,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              cursorColor: c.onSlip,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => save(),
              style: blockDisplay(30, weight: 640, color: c.onSlip),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'What crossed your mind?',
                hintStyle: blockDisplay(30, weight: 560, color: hint),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Your task keeps going',
                    style: blockType(15, weight: 500, color: c.onSlip),
                  ),
                ),
                PressDip(
                  child: FilledButton(
                    onPressed: save,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.onSlip,
                      foregroundColor: c.slip,
                      minimumSize: const Size(100, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: blockType(17, weight: 680, height: 1.2),
                    ),
                    child: const Text('Keep it'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showBlockUnstuck(BuildContext context) async {
  final s = SampleScope.of(context);
  final step = await _sheet<String>(
    context,
    BlockColors.of(context).ground,
    const _UnstuckSheet(),
  );
  if (step != null) s.update(() => s.smallerStep = step);
}

class _UnstuckSheet extends StatelessWidget {
  const _UnstuckSheet();

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: 24,
        bottom: MediaQuery.viewPaddingOf(context).bottom + 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(blockEdge, 0, blockEdge, 12),
            child: Text('Try something smaller', style: blockDisplay(32)),
          ),
          for (final step in s.smallerSteps)
            InkWell(
              onTap: () => Navigator.of(context).pop(step),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: blockEdge,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        step,
                        style: blockType(18, weight: 560, height: 1.35),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(PIcon.forward(context), size: 20, color: c.accent),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: blockEdge),
            child: Align(
              alignment: Alignment.centerLeft,
              child: BlockTextButton(
                label: 'Edit these suggestions',
                flush: true,
                color: c.quiet,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Coming back: the paused block is already most of the screen.
class BlockResume extends StatelessWidget {
  const BlockResume({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final tone = c.paused;
    final pad = MediaQuery.viewPaddingOf(context);
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              blockEdge,
              pad.top + 20,
              blockEdge,
              22,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Done before the pause',
                  style: blockType(15, color: c.quiet),
                ),
                const SizedBox(height: 4),
                Text(
                  s.steps.first.text,
                  style: blockType(17.5, weight: 540, height: 1.35),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: tone.fill,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                blockEdge,
                22,
                blockEdge,
                pad.bottom + 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StepTicks(tone: tone),
                  const SizedBox(height: 18),
                  Text(
                    '${s.taskTitle}, paused yesterday at 18:40',
                    style: blockType(17, weight: 580, color: tone.quiet),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.nextStep,
                            style: blockDisplay(52, color: tone.ink),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Your note: ${s.note}',
                            style: blockType(17, color: tone.quiet),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  BlockButton(
                    label: 'Resume',
                    icon: PIcon.play(context),
                    tone: tone,
                    onTap: () {
                      s.start();
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const BlockTheme(child: BlockShell(focus: true)),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 28,
                    children: [
                      BlockTextButton(
                        label: 'Make it smaller',
                        flush: true,
                        color: tone.ink,
                        onTap: () => showBlockUnstuck(context),
                      ),
                      BlockTextButton(
                        label: 'Not this one now',
                        flush: true,
                        color: tone.quiet,
                        onTap: () =>
                            Navigator.of(context).pushNamed('/b/today'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Everything pending, set as one wall of type. Only one line stays lit.
class BlockOverwhelmed extends StatelessWidget {
  const BlockOverwhelmed({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final tone = c.running;
    final pad = MediaQuery.viewPaddingOf(context);
    final (title, why) = s.pick;
    final pending = [
      for (final a in s.agenda) a.title,
      for (final t in s.captures) t.text,
    ];
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: pad.top + 8),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: IconButton(
                tooltip: 'Close',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(PIcon.close(context), size: 24, color: c.ink),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              label: '${pending.length} things pending, set aside for now',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(blockEdge, 0, blockEdge, 14),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    maxHeight: double.infinity,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.2,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            for (final p in pending)
                              TextSpan(
                                text: '$p  ',
                                style: blockDisplay(
                                  36,
                                  weight: p == title ? 760 : 520,
                                  color: p == title
                                      ? c.ink
                                      : Color.lerp(c.ground, c.quiet, .42),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: tone.fill,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              blockEdge,
              24,
              blockEdge,
              pad.bottom + 10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The rest can wait. Only this:',
                  style: blockType(17, weight: 520, color: tone.quiet),
                ),
                const SizedBox(height: 8),
                TextSwap(title, style: blockDisplay(42, color: tone.ink)),
                const SizedBox(height: 10),
                TextSwap(why, style: blockType(17, color: tone.quiet)),
                const SizedBox(height: 22),
                BlockButton(
                  label: 'Start with this',
                  icon: PIcon.play(context),
                  tone: tone,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: 4),
                Center(
                  child: BlockTextButton(
                    label: 'Show me a different one',
                    color: tone.ink,
                    onTap: () => s.update(() => s.pickIndex++),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
