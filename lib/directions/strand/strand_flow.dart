import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/announce.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_style.dart';
import 'strand_tangle.dart';
import 'strand_thread.dart';
import 'strand_when.dart';
import 'strand_words.dart';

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
  final kept = await strandSheet<AgendaItem>(context, const _CaptureSheet());
  if (kept == null || !context.mounted) return;
  s.capture(kept);
  // Sighted users see the bottom piece answer; a toast would only cover it.
  if (s.busy) announceKept(context, context.tr(s.nextStep));
}

class _CaptureSheet extends StatefulWidget {
  const _CaptureSheet();

  @override
  State<_CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<_CaptureSheet> {
  final _title = TextEditingController();

  /// Holds the focus of everything that is written here.
  final _writing = FocusNode(canRequestFocus: false, skipTraversal: true);
  When _when = noDay;
  String _note = '';
  final _steps = <SampleStep>[];

  // What was asked for, beyond the words.
  bool _noted = false, _stepped = false, _timed = false;

  @override
  void dispose() {
    _title.dispose();
    _writing.dispose();
    super.dispose();
  }

  void _remind() => setState(() {
    final day = _when.day ?? today;
    _timed = true;
    _when = (
      day: day,
      time: _when.time ?? firstHour(day),
      remind: true,
      someday: false,
    );
  });

  void _save() {
    // A step still being written is taken as it is.
    FocusScope.of(context).unfocus();
    FocusManager.instance.applyFocusChangesIfNeeded();
    final title = _title.text.trim();
    Navigator.of(context).pop(
      title.isEmpty
          ? null
          : AgendaItem(
              title,
              day: _when.day,
              time: _when.time,
              remind: _when.remind,
              note: _note,
              steps: _steps,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: math.max(media.viewInsets.bottom, media.viewPadding.bottom),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The step stays in sight while something else is written down.
                  CustomPaint(
                    painter: _RowThread(s.busy ? c.thread : c.loose),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(hang, 18, edge, 14),
                      child: Text(
                        s.busy ? context.tr(s.nextStep) : '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: strandType(16, weight: 560, color: c.mark),
                      ),
                    ),
                  ),
                  Focus(
                    focusNode: _writing,
                    child: CustomPaint(
                      painter: _RowThread(s.busy ? c.thread : c.loose),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _words(context, c),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  StrandWhen(
                    _when,
                    writing: _writing,
                    hours: _timed,
                    onChanged: (when) => setState(() => _when = when),
                  ),
                  _offers(context),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(edge, 10, edge, 14),
            child: StrandButton(label: context.tr('Keep it'), onTap: _save),
          ),
        ],
      ),
    );
  }

  List<Widget> _words(BuildContext context, StrandColors c) {
    const pad = EdgeInsets.fromLTRB(hang, 0, edge, 0);
    return [
      CustomPaint(
        painter: _ForkPainter(c, goesOn: _noted || _steps.isNotEmpty),
        child: Padding(
          padding: pad.add(const EdgeInsets.symmetric(vertical: 8)),
          child: StrandField(
            onSheet: true,
            child: TextField(
              controller: _title,
              autofocus: true,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              style: strandType(22, weight: 520, height: 1.3, color: c.ink),
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(fieldPad),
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
      ),
      if (_noted)
        CustomPaint(
          key: const ValueKey('note'),
          painter: _BranchPainter(c, goesOn: _steps.isNotEmpty),
          child: Padding(
            padding: pad,
            child: StrandWords(
              '',
              label: 'Add a note',
              hint: true,
              starts: true,
              onSheet: true,
              style: strandType(17, weight: 480, color: c.ink),
              onChanged: (text) => _note = text,
            ),
          ),
        ),
      for (final (i, step) in _steps.indexed)
        CustomPaint(
          key: ObjectKey(step),
          painter: _BranchPainter(
            c,
            loop: i,
            at: StrandAddStep.middle(context),
            goesOn: i < _steps.length - 1,
          ),
          child: Padding(
            padding: pad,
            child: StrandWords(
              step.text,
              label: 'Step',
              onSheet: true,
              style: StrandAddStep.type(c.ink),
              onLeft: (text) => text.isEmpty
                  ? setState(() => _steps.remove(step))
                  : step.text = text,
            ),
          ),
        ),
      if (_stepped)
        Padding(
          // Keyed, or the row above it would take its place and its cursor.
          key: const ValueKey('add'),
          padding: pad,
          child: StrandAddStep(
            starts: true,
            onSheet: true,
            onAdd: (text) => setState(() => _steps.add(SampleStep(text))),
          ),
        ),
    ];
  }

  /// What it can also have. Each goes to its own place once it is asked for.
  Widget _offers(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: edge),
    child: Wrap(
      spacing: 8,
      children: [
        for (final (label, used, ask) in [
          ('Note', _noted, () => setState(() => _noted = true)),
          ('Steps', _stepped, () => setState(() => _stepped = true)),
          ('Remind me', _timed, _remind),
        ])
          if (!used)
            StrandSmallButton(
              icon: PIcon.add(context),
              label: context.tr(label),
              onTap: ask,
            ),
      ],
    ),
  );
}

class _RowThread extends CustomPainter {
  _RowThread(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTWH(threadX - 1.25, 0, 2.5, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_RowThread o) => o.color != color;
}

/// What is being written hangs from a strand of its own.
class _ForkPainter extends CustomPainter {
  _ForkPainter(this.c, {required this.goesOn});
  final StrandColors c;

  /// Whether a note or steps follow.
  final bool goesOn;

  static const _end = Offset(threadX + 22, 35);

  @override
  void paint(Canvas canvas, Size size) {
    if (goesOn) {
      const down = Offset(0, 8);
      final foot = Offset(_end.dx, size.height);
      LooseThread([_end - down, _end, _end + down, foot, foot + down])
          .paint(canvas, c.branch, c.raised);
    }
    canvas.drawPath(
      Path()
        ..moveTo(threadX, 0)
        ..cubicTo(threadX, 20, threadX + 4, 34, _end.dx, _end.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.5
        ..color = c.branch,
    );
    canvas.drawCircle(_end, 5, Paint()..color = c.branch);
  }

  @override
  bool shouldRepaint(_ForkPainter o) => o.c != c || o.goesOn != goesOn;
}

/// The same strand further down, with a loop for each step.
class _BranchPainter extends CustomPainter {
  _BranchPainter(this.c, {this.loop, this.at = 0, required this.goesOn});
  final StrandColors c;
  final int? loop;

  /// How far down the loop is.
  final double at;
  final bool goesOn;

  // They take turns, so two in a row never look alike.
  static const _loops = [
    [
      Offset(1, -7),
      Offset(-3, 4),
      Offset(-11, 7),
      Offset(-16, 0),
      Offset(-11, -6),
      Offset(-3, -3),
      Offset(1, 7),
    ],
    [
      Offset(2, -8),
      Offset(0, 2),
      Offset(-7, 9),
      Offset(-14, 5),
      Offset(-14, -3),
      Offset(-6, -5),
      Offset(1, 5),
    ],
    [
      Offset(0, -9),
      Offset(-2, 1),
      Offset(-9, 6),
      Offset(-15, 3),
      Offset(-13, -6),
      Offset(-5, -6),
      Offset(2, 5),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (loop == null && !goesOn) return;
    const x = threadX + 22;
    final foot = goesOn ? size.height : at + 20;
    LooseThread([
      const Offset(x, -8),
      const Offset(x, 0),
      const Offset(x, 8),
      if (loop case final i?) ...[
        for (final o in _loops[i % _loops.length]) Offset(x, at) + o,
        Offset(x, at + 14),
      ],
      Offset(x, foot),
      Offset(x, foot + 8),
    ]).paint(canvas, c.branch, c.raised);
  }

  @override
  bool shouldRepaint(_BranchPainter o) =>
      o.c != c || o.loop != loop || o.at != at || o.goesOn != goesOn;
}

/// One choice in a sheet. It closes the sheet and hands [choice] back.
class StrandSheetRow extends StatelessWidget {
  const StrandSheetRow(this.text, this.choice, {super.key, this.opens = false});
  final String text;
  final VoidCallback choice;

  /// It leads to another screen.
  final bool opens;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: edge, vertical: 4),
      child: TextButton(
        onPressed: () => Navigator.of(context).pop(choice),
        style: TextButton.styleFrom(
          backgroundColor: c.wash,
          foregroundColor: c.mark,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: strandType(17.5, weight: 560, height: 1.35),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(context.tr(text))),
            if (opens) const StrandOpens(line: 17.5 * 1.35),
          ],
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
          if (s.easy.isNotEmpty) ...[
            const SizedBox(height: 12),
            StrandSheetRow('Switch to an easier task', change, opens: true),
          ],
        ],
      ),
    );
  }
}
