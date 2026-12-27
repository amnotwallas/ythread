import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_style.dart';
import 'strand_thread.dart';

/// Everything pending is one tangle. One strand is pulled free of it.
class StrandOverwhelmed extends StatefulWidget {
  const StrandOverwhelmed({super.key});

  @override
  State<StrandOverwhelmed> createState() => _StrandOverwhelmedState();
}

class _StrandOverwhelmedState extends State<StrandOverwhelmed>
    with SingleTickerProviderStateMixin {
  List<(AgendaItem, String?)>? _picks;
  int _turn = 0;
  bool _begun = false;
  final _tangle = _Tangle();
  late final pull = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // They stay as they were while the screen closes, when the task that was
    // taken is no longer waiting.
    _picks ??= SampleScope.of(context).picks;
    if (pull.status == AnimationStatus.dismissed) _pull();
  }

  void _pull() =>
      reduceMotion(context) ? pull.value = 1 : pull.forward(from: 0);

  @override
  void dispose() {
    pull.dispose();
    super.dispose();
  }

  void _begin(AgendaItem item) {
    // A second tap while the screen closes.
    if (_begun) return;
    _begun = true;
    SampleScope.of(context).begin(item);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final pad = MediaQuery.viewPaddingOf(context);
    final picks = _picks!;
    final (item, why) = picks[_turn % picks.length];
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
              child: CustomPaint(
                painter: _TanglePainter(c, _tangle, _turn, pull),
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: OnThread(
              tone: c.ink,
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
                    if (why != null) ...[
                      const SizedBox(height: 10),
                      TextSwap(
                        context.tr(why),
                        style: strandType(17, color: c.quiet),
                      ),
                    ],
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
                  onTap: () => _begin(item),
                ),
                if (picks.length > 1) ...[
                  const SizedBox(height: 6),
                  StrandSmallButton(
                    label: context.tr('Show me a different one'),
                    onTap: () {
                      setState(() => _turn++);
                      _pull();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The threads of the drawing. Finding where a tangle crosses itself takes a
/// while, so it is done once for each size.
class _Tangle {
  Size? _size;
  late LooseThread rest;
  late List<LooseThread> free;

  void fit(Size size) {
    if (size == _size) return;
    _size = size;
    final h = size.height;
    final middle = Offset(size.width * .55, h * .43);
    final reach = Offset(math.min(size.width * .38, h * .56), h * .40);
    Offset at(double x, double y) =>
        middle + Offset(x * reach.dx, y * reach.dy);

    // One loop after another, of all sizes, on a slow way around the middle.
    final loops = [
      for (var u = 0.0; u < _turns; u += .19)
        () {
          final loop = .38 + .11 * math.sin(1.7 * u + 1);
          final way = .54 + .08 * math.sin(2.3 * u);
          return at(
            way * math.cos(u - 2) + loop * math.cos(4.4 * u),
            way * math.sin(u - 2) + loop * math.sin(4.4 * u),
          );
        }(),
    ];
    rest = LooseThread([
      ...loops,
      // Ends on its way, without a hook.
      loops.last * 2 - loops[loops.length - 2],
    ], apart: 1 << 20);
    free = [
      for (final loops in _loops)
        LooseThread([
          for (final (x, y) in loops) at(x, y),
          Offset(threadX + 34, h * .82),
          Offset(threadX + 7, h * .90),
          // A little further than the edge, or a seam would show.
          for (final y in const [-12.0, 2.0, 16.0]) Offset(threadX, h + y),
        ], apart: 1 << 20),
    ];
  }

  static const _turns = 14.1;

  /// The way a strand takes out of the tangle. They take turns.
  static const _loops = [
    [
      (.30, -.30),
      (.60, -.66),
      (.92, -.24),
      (.70, .36),
      (.20, .44),
      (-.10, .06),
      (.16, -.32),
      (.46, -.04),
      (.24, .42),
      (-.24, .66),
      (-.66, .76),
    ],
    [
      (.62, .50),
      (.72, -.06),
      (.34, -.56),
      (-.24, -.60),
      (-.56, -.18),
      (-.28, .20),
      (.06, -.08),
      (-.18, -.44),
      (-.62, -.26),
      (-.74, .10),
      (-.72, .46),
      (-.86, .74),
    ],
    [
      (-.30, -.62),
      (.14, -.74),
      (.42, -.36),
      (.14, .02),
      (-.16, -.24),
      (.12, -.52),
      (.60, -.30),
      (.74, .26),
      (.34, .56),
      (-.20, .50),
      (-.62, .70),
    ],
  ];
}

class _TanglePainter extends CustomPainter {
  _TanglePainter(this.c, this.tangle, this.turn, this.pull)
    : super(repaint: pull);
  final StrandColors c;
  final _Tangle tangle;
  final int turn;
  final Animation<double> pull;

  @override
  void paint(Canvas canvas, Size size) {
    tangle
      ..fit(size)
      ..rest.paint(canvas, Color.lerp(c.loose, c.ground, .35)!, c.ground);
    final free = tangle.free, t = pull.value;
    // The one before goes back into the tangle.
    if (turn > 0 && t < .3) {
      free[(turn - 1) % free.length].paint(
        canvas,
        c.ink.withValues(alpha: 1 - t / .3),
        c.ground,
      );
    }
    free[turn % free.length].paint(
      canvas,
      c.ink,
      c.ground,
      shown: Motion.calm.transform(t),
      over: true,
    );
  }

  @override
  bool shouldRepaint(_TanglePainter o) => o.c != c || o.turn != turn;
}
