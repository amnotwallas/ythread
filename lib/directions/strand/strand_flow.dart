import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/announce.dart';
import '../../prototype/dates.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_style.dart';
import 'strand_thread.dart';
import 'strand_when.dart';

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

/// What was written, and its day if it has one.
typedef _Capture = ({String text, DateTime? day});

Future<void> showStrandCapture(BuildContext context) async {
  final s = SampleScope.of(context);
  final kept = await strandSheet<_Capture>(context, const _CaptureSheet());
  if (kept == null || kept.text.isEmpty || !context.mounted) return;
  s.capture(kept.text, day: kept.day);
  // Sighted users see the bottom piece answer; a toast would only cover it.
  if (s.busy) announceKept(context, context.tr(s.nextStep));
}

class _CaptureSheet extends StatefulWidget {
  const _CaptureSheet();

  @override
  State<_CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<_CaptureSheet> {
  final field = TextEditingController();

  /// Null leaves it with the ideas.
  DateTime? _day;
  bool _month = false;

  void _pick(DateTime? day) => setState(() {
    _day = day;
    _month = false;
  });

  /// The keyboard makes way for the month.
  void _openMonth() {
    FocusScope.of(context).unfocus();
    setState(() => _month = true);
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void save() =>
      Navigator.of(context).pop((text: field.text.trim(), day: _day));

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final media = MediaQuery.of(context);
    final other = _day != null && _day != today && _day != tomorrow;
    return Padding(
      padding: EdgeInsets.only(
        bottom: math.max(media.viewInsets.bottom, media.viewPadding.bottom),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The step stays in sight while something else is written down.
            CustomPaint(
              painter: _RowThread(c),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hang, 18, edge, 14),
                child: Text(
                  s.busy ? context.tr(s.nextStep) : '',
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
            Padding(
              padding: const EdgeInsets.fromLTRB(edge, 10, edge, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StrandChoice(
                    context.tr('Ideas'),
                    on: _day == null,
                    onTap: () => _pick(null),
                  ),
                  for (final (name, day) in [
                    ('Today', today),
                    ('Tomorrow', tomorrow),
                  ])
                    StrandChoice(
                      context.tr(name),
                      on: _day == day,
                      onTap: () => _pick(day),
                    ),
                  StrandChoice(
                    other ? context.day(_day!) : context.tr('Another day'),
                    on: other,
                    onTap: _openMonth,
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: motion(context, Motion.resize),
              curve: Motion.ease,
              alignment: Alignment.topCenter,
              child: _month
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: StrandMonth(selected: _day, onPick: _pick),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(edge, 14, edge, 14),
              child: StrandButton(label: context.tr('Keep it'), onTap: save),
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
    this.action = false,
  });
  final String text;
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
            context.tr(text),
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
    _UnstuckSheet(
      change: () => strandPush<void>(context, const StrandOverwhelmed()),
    ),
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
                s.waiting.length,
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
