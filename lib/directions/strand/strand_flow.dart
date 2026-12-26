import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/announce.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_opening.dart';
import 'strand_shell.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

enum StrandOpen { none, capture, unstuck }

/// One step, one line. The thread is plucked when a step begins or ends and
/// then comes to rest; it never keeps moving.
class StrandFocus extends StatefulWidget {
  const StrandFocus({super.key, this.open = StrandOpen.none});
  final StrandOpen open;

  @override
  State<StrandFocus> createState() => _StrandFocusState();
}

class _StrandFocusState extends State<StrandFocus>
    with SingleTickerProviderStateMixin {
  late final pluck = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!reduceMotion(context)) pluck.forward(from: 0);
      // The keyboard only opens once the window itself has focus.
      if (widget.open != StrandOpen.none) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
      }
      if (widget.open == StrandOpen.capture) await showStrandCapture(context);
      if (widget.open == StrandOpen.unstuck && mounted) {
        await showStrandUnstuck(context);
      }
    });
  }

  @override
  void dispose() {
    pluck.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final pad = MediaQuery.viewPaddingOf(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          Expanded(
            child: CustomPaint(
              painter: _PluckPainter(pluck, c.thread, pad.top + 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: pad.top + 8),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(hang, 0, 8, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(s.taskTitle),
                            style: strandType(17, weight: 600, color: c.thread),
                          ),
                        ),
                        StrandIconButton(
                          icon: Icon(PIcon.collapse(context)),
                          label: context.tr('Back to Today'),
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(hang, 0, edge, 0),
                      child: Align(
                        alignment: const Alignment(-1, -.35),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextSwap(
                                context.tr(
                                  s.finished
                                      ? 'That was the last step.'
                                      : s.nextStep,
                                ),
                                style: strandType(
                                  36,
                                  weight: 640,
                                  height: 1.18,
                                  spacing: -.4,
                                ),
                              ),
                              const SizedBox(height: 18),
                              if (s.finished || s.note.isNotEmpty)
                                Text(
                                  context.tr(
                                    s.finished
                                        ? 'Nothing else is waiting on this task.'
                                        : s.note,
                                  ),
                                  style: strandType(17, color: c.quiet),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (s.keptNow > 0)
                    OnThread(
                      above: Strand.none,
                      below: Strand.none,
                      knot: Knot.branch,
                      // The shape that never goes behind the thick thread.
                      turn: 3,
                      knotY: 13,
                      padding: const EdgeInsets.fromLTRB(hang + 6, 0, edge, 20),
                      child: Text(
                        s.keptNow == 1
                            ? context.tr('1 thought kept for later')
                            : context.tr('{0} thoughts kept for later', [
                                s.keptNow,
                              ]),
                        style: strandType(16, weight: 520, color: c.branch),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(edge, 0, edge, pad.bottom + 10),
            child: Column(
              children: [
                StrandButton(
                  label: context.tr(s.finished ? 'Finish task' : 'Step done'),
                  icon: PIcon.check(context),
                  onTap: () {
                    if (s.finished) {
                      Navigator.of(context).maybePop();
                      return;
                    }
                    s.completeStep();
                    if (!reduceMotion(context)) pluck.forward(from: 0);
                  },
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: StrandTextButton(
                        label: context.tr('Pause'),
                        onTap: () {
                          s.pause();
                          Navigator.of(context).maybePop();
                        },
                      ),
                    ),
                    Flexible(
                      child: StrandTextButton(
                        label: context.tr('I’m stuck'),
                        onTap: () => showStrandUnstuck(context),
                      ),
                    ),
                    Flexible(
                      child: StrandTextButton(
                        label: context.tr('Capture'),
                        color: c.branch,
                        onTap: () => showStrandCapture(context),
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

class _PluckPainter extends CustomPainter {
  _PluckPainter(this.t, this.color, this.top) : super(repaint: t);
  final Animation<double> t;
  final Color color;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(Offset(threadX, top), 4, Paint()..color = color);
    final v = t.value;
    // A string settling: amplitude decays to rest.
    final amp = v == 0 || v == 1
        ? 0.0
        : 9 * math.exp(-4.2 * v) * math.sin(v * 34);
    final path = Path()..moveTo(threadX, top);
    for (var y = top; y <= size.height; y += 6) {
      path.lineTo(
        threadX + amp * math.sin(math.pi * (y - top) / (size.height - top)),
        y,
      );
    }
    path.lineTo(threadX, size.height);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_PluckPainter o) => o.color != color || o.top != top;
}

Future<T?> strandSheet<T>(BuildContext context, Widget child) {
  final c = StrandColors.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: c.raised,
    barrierColor: Colors.black.withValues(alpha: .36),
    sheetAnimationStyle: AnimationStyle(
      duration: motion(context, Motion.sheetIn),
      reverseDuration: motion(context, Motion.sheetOut),
      curve: Motion.ease,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => StrandTheme(child: child),
  );
}

Future<void> showStrandCapture(BuildContext context) async {
  final s = SampleScope.of(context);
  final text = await strandSheet<String>(context, const _CaptureSheet());
  if (text == null || text.trim().isEmpty || !context.mounted) return;
  s.capture(text.trim());
  // Sighted users see the new branch; a toast would only cover the main action.
  announceKept(context, context.tr(s.nextStep));
}

class _CaptureSheet extends StatefulWidget {
  const _CaptureSheet();

  @override
  State<_CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<_CaptureSheet> {
  final field = TextEditingController();

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void save() => Navigator.of(context).pop(field.text);

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: math.max(media.viewInsets.bottom, media.viewPadding.bottom),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The task stays in sight while the thought is written down.
            CustomPaint(
              painter: _RowThread(c),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hang, 18, edge, 14),
                child: Text(
                  context.tr(s.nextStep),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: strandType(16, weight: 560, color: c.thread),
                ),
              ),
            ),
            CustomPaint(
              painter: _ForkPainter(c),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hang + 6, 8, edge, 8),
                child: TextField(
                  controller: field,
                  autofocus: true,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => save(),
                  style: strandType(22, weight: 520, height: 1.3, color: c.ink),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: context.tr('What crossed your mind?'),
                    hintStyle: strandType(
                      22,
                      weight: 420,
                      height: 1.3,
                      color: c.quiet,
                    ),
                  ),
                ),
              ),
            ),
            CustomPaint(
              painter: _RowThread(c),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hang + 6, 6, edge, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('Goes to your inbox'),
                        style: strandType(15, color: c.quiet),
                      ),
                    ),
                    PressDip(
                      child: FilledButton(
                        onPressed: save,
                        style: FilledButton.styleFrom(
                          backgroundColor: c.thread,
                          foregroundColor: c.onThread,
                          minimumSize: const Size(96, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: strandType(17, weight: 640, height: 1.2),
                        ),
                        child: Text(context.tr('Keep it')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowThread extends CustomPainter {
  _RowThread(this.c);
  final StrandColors c;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(threadX - 1.25, 0, 2.5, size.height),
    Paint()..color = c.thread,
  );

  @override
  bool shouldRepaint(_RowThread o) => o.c != c;
}

class _ForkPainter extends CustomPainter {
  _ForkPainter(this.c);
  final StrandColors c;

  @override
  void paint(Canvas canvas, Size size) {
    _RowThread(c).paint(canvas, size);
    canvas.drawPath(
      Path()
        ..moveTo(threadX, 0)
        ..cubicTo(threadX, 20, threadX + 4, 34, threadX + 22, 35),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.5
        ..color = c.branch,
    );
    canvas.drawCircle(
      const Offset(threadX + 22, 35),
      5,
      Paint()..color = c.branch,
    );
  }

  @override
  bool shouldRepaint(_ForkPainter o) => o.c != c;
}

/// One choice in a sheet. It closes the sheet and hands [choice] back.
class StrandSheetRow extends StatelessWidget {
  const StrandSheetRow(
    this.text,
    this.choice, {
    super.key,
    this.args = const [],
    this.action = false,
  });
  final String text;
  final List<Object> args;
  final VoidCallback choice;

  /// Something to do, rather than one of several answers.
  final bool action;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(choice),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 16),
          child: Text(
            context.tr(text, args),
            style: strandType(
              18,
              weight: action ? 620 : 520,
              height: 1.35,
              color: action ? c.thread : c.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Something smaller to do, or another task altogether.
Future<void> showStrandUnstuck(BuildContext context) async {
  final choice = await strandSheet<VoidCallback>(
    context,
    _UnstuckSheet(change: () => strandPush(context, const StrandOverwhelmed())),
  );
  choice?.call();
}

class _UnstuckSheet extends StatelessWidget {
  const _UnstuckSheet({required this.change});
  final VoidCallback change;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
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
                context.tr('Do something smaller'),
                style: strandType(24, weight: 640, height: 1.25),
              ),
            ),
          ),
          for (final step in s.current.smaller)
            StrandSheetRow(step, () => s.update(() => s.smallerStep = step)),
          if (s.pick != null) ...[
            Divider(height: 17, indent: 28, endIndent: 28, color: c.rule),
            StrandSheetRow('Switch to an easier task', change, action: true),
          ],
        ],
      ),
    );
  }
}

/// Shown when coming back after a while. The slack in the thread is the pause.
class StrandResume extends StatelessWidget {
  const StrandResume({super.key});

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final pad = MediaQuery.viewPaddingOf(context);
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                          from: pad.top + 6,
                          padding: EdgeInsets.fromLTRB(
                            hang,
                            pad.top + 20,
                            edge,
                            28,
                          ),
                          child: Text(
                            context.tr(s.taskTitle),
                            style: strandType(17, weight: 600, color: c.thread),
                          ),
                        ),
                        OnThread(
                          knot: Knot.done,
                          knotY: 14,
                          padding: const EdgeInsets.fromLTRB(hang, 2, edge, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(s.steps.first.text),
                                style: strandType(17, color: c.quiet),
                              ),
                              Text(
                                context.tr('The last thing you finished'),
                                style: strandType(15, color: c.quiet),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 128,
                          child: CustomPaint(
                            painter: _SlackPainter(c.thread),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: 156,
                                right: edge,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  context.tr('Paused yesterday\nat 18:40'),
                                  style: strandType(16.5, weight: 520),
                                ),
                              ),
                            ),
                          ),
                        ),
                        OnThread(
                          below: Strand.now,
                          padding: const EdgeInsets.fromLTRB(
                            hang,
                            26,
                            edge,
                            30,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('You were about to'),
                                style: strandType(
                                  17,
                                  weight: 520,
                                  color: c.quiet,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                context.tr(s.nextStep),
                                style: strandType(
                                  31,
                                  weight: 640,
                                  height: 1.2,
                                  spacing: -.2,
                                ),
                              ),
                              if (s.note.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 14),
                                  child: Text(
                                    context.tr('Your note: {0}', [
                                      context.tr(s.note),
                                    ]),
                                    style: strandType(17, color: c.quiet),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Expanded(
                          child: OnThread(
                            below: Strand.ahead,
                            child: SizedBox(height: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(edge, 0, edge, pad.bottom + 10),
            child: Column(
              children: [
                StrandButton(
                  label: context.tr('Resume'),
                  icon: PIcon.play(context),
                  onTap: () {
                    s.start();
                    Navigator.of(context)
                        .pushReplacement(fadeTo(context, const StrandShell()));
                  },
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: StrandTextButton(
                        label: context.tr('I’m stuck'),
                        onTap: () => showStrandUnstuck(context),
                      ),
                    ),
                    Flexible(
                      child: StrandTextButton(
                        label: context.tr('Not this one now'),
                        color: c.quiet,
                        onTap: () => Navigator.of(context).pushNamed('/today'),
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

class _SlackPainter extends CustomPainter {
  _SlackPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(threadX, 0)
        ..cubicTo(
          threadX,
          h * .42,
          threadX + 104,
          h * .10,
          threadX + 98,
          h * .52,
        )
        ..cubicTo(
          threadX + 92,
          h * .92,
          threadX + 16,
          h * .86,
          threadX + 26,
          h * .50,
        )
        ..cubicTo(
          threadX + 34,
          h * .24,
          threadX + 74,
          h * .36,
          threadX + 52,
          h * .60,
        )
        ..cubicTo(threadX + 34, h * .80, threadX, h * .72, threadX, h),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_SlackPainter o) => o.color != color;
}

/// Everything pending is one tangle. One thread is pulled free of it.
class StrandOverwhelmed extends StatefulWidget {
  const StrandOverwhelmed({super.key});

  @override
  State<StrandOverwhelmed> createState() => _StrandOverwhelmedState();
}

class _StrandOverwhelmedState extends State<StrandOverwhelmed>
    with SingleTickerProviderStateMixin {
  (AgendaItem, String)? _pick;
  late final pull = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (pull.status == AnimationStatus.dismissed) {
      reduceMotion(context) ? pull.value = 1 : pull.forward();
    }
  }

  @override
  void dispose() {
    pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final pad = MediaQuery.viewPaddingOf(context);
    // Kept while the screen closes, when the task is no longer waiting.
    final (item, why) = _pick = s.pick ?? _pick!;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: pad.top + 8),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: StrandIconButton(
                icon: Icon(PIcon.close(context)),
                label: context.tr('Close'),
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Semantics(
              label: context.tr('{0} pending tasks, set aside for now', [
                s.agenda.length,
              ]),
              child: CustomPaint(painter: _TanglePainter(c, pull)),
            ),
          ),
          Expanded(
            flex: 6,
            child: OnThread(
              below: Strand.now,
              padding: const EdgeInsets.fromLTRB(hang, 24, edge, 24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Leave the rest where it is. Only this:'),
                      style: strandType(17, color: c.quiet),
                    ),
                    const SizedBox(height: 8),
                    TextSwap(
                      context.tr(item.title),
                      style: strandType(
                        31,
                        weight: 640,
                        height: 1.2,
                        spacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextSwap(
                      context.tr(why),
                      style: strandType(17, color: c.quiet),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(edge, 0, edge, pad.bottom + 10),
            child: Column(
              children: [
                StrandButton(
                  label: context.tr('Start with this'),
                  icon: PIcon.play(context),
                  onTap: () {
                    s.begin(item);
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                ),
                const SizedBox(height: 6),
                StrandTextButton(
                  label: context.tr('Show me a different one'),
                  onTap: () {
                    s.update(() => s.pickIndex++);
                    if (!reduceMotion(context)) pull.forward(from: .35);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TanglePainter extends CustomPainter {
  _TanglePainter(this.c, this.pull) : super(repaint: pull);
  final StrandColors c;
  final Animation<double> pull;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Motion.ease.transform(pull.value);
    final w = size.width, h = size.height;
    final cx = w * .56, cy = h * .44;
    final rx = w * .33, ry = h * .36;

    Offset loop(double u, double a, double b, double phase) => Offset(
      cx + rx * (.72 * math.cos(a * u + phase) + .28 * math.cos(b * u)),
      cy +
          ry *
              (.70 * math.sin((a + 1) * u + phase * 1.7) +
                  .30 * math.sin(b * u + phase)),
    );

    Path strand(double a, double b, double phase, double from, double to) {
      final p = Path();
      for (var i = 0; i <= 220; i++) {
        final o = loop(from + (to - from) * i / 220, a, b, phase);
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p;
    }

    final muted = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(c.quiet, c.quiet.withValues(alpha: .42), t)!;
    canvas.drawPath(strand(2, 5, .4, 0, 6.28), muted);
    canvas.drawPath(strand(3, 4, 2.1, 0, 6.28), muted);
    canvas.drawPath(strand(1, 6, 4.0, 0, 6.28), muted);

    // The free strand: loops inside the tangle, then runs out to the thread.
    final green = strand(2, 3, 1.2, 0, 3.6);
    final exit = loop(3.6, 2, 3, 1.2);
    green
      ..cubicTo(
        exit.dx - 50,
        exit.dy + h * .22,
        threadX,
        h * .62,
        threadX,
        h - 6,
      )
      ..lineTo(threadX, h + 2);
    final metric = green.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * (.35 + .65 * t)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = c.thread,
    );
  }

  @override
  bool shouldRepaint(_TanglePainter o) => o.c != c;
}
