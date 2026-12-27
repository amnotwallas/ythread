import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_dock.dart';
import 'strand_flow.dart';
import 'strand_arrive.dart';
import 'strand_snail_path.dart';
import 'strand_row.dart';
import 'strand_style.dart';
import 'strand_task.dart';
import 'strand_tangle.dart';
import 'strand_thread.dart';
import 'strand_walk.dart';

/// Answers one question: what do I do now? The dock below carries the action,
/// the rest of the day waits further down the thread, and what is finished is
/// further up.
class StrandToday extends StatefulWidget {
  const StrandToday({super.key, required this.here});

  /// Whether this is the place someone is in.
  final bool here;

  @override
  State<StrandToday> createState() => _StrandTodayState();
}

/// What a page says, above the snail and below it.
typedef _Page = ({Widget head, List<Widget> below});

class _StrandTodayState extends State<StrandToday>
    with SingleTickerProviderStateMixin {
  AgendaItem? _task;

  // Another task is another page and another path, further down the thread.
  GlobalKey _key = GlobalKey();
  GlobalKey<SnailPathState> _snail = GlobalKey();
  final _here = GlobalKey(), _latest = GlobalKey();
  late _Page _page;
  late bool _goesOn;
  late ThreadJoint _into;

  /// The page the snail is leaving, how tall its task was and how far down it
  /// had been scrolled.
  ({
    GlobalKey key,
    _Page page,
    SnailLeft snail,
    double height,
    double scrolled,
  })?
  _left;

  /// Until the page is back at its top, in the next frame.
  double _held = 0;

  /// What the snail knew when it set off. The rest waits until it is there.
  ({double progress, bool more})? _set;
  bool _hurried = false;

  late final _walk = AnimationController.unbounded(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(_arrive);
    });

  void _arrive() {
    _walk.stop();
    _left = null;
    _set = null;
    _held = 0;
  }

  bool _more(SampleState s) => s.steps.length - s.current.stepsDone > 1;

  void _follow(SampleState s) {
    final settled = Arrive.of(context)?.clock.value ?? Arrive.settled;
    final before = _task;
    _task = s.current;
    if (before == null) return;
    if (identical(before, s.current)) {
      final set = _set;
      if (set == null || _hurried) return;
      if (s.running && s.undo == null && s.progress == set.progress) return;
      // Someone is already going on, so it does not take its time.
      _hurried = true;
      final rest = StrandWalk.seconds - _walk.value;
      _walk.animateTo(StrandWalk.seconds, duration: _seconds(rest / 2));
      return;
    }
    final scroll = PrimaryScrollController.of(context);
    // Someone is looking at what is finished, further up.
    final up = scroll.hasClients && scroll.offset < 0;
    if (up) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && scroll.hasClients) scroll.jumpTo(0);
      });
    }
    final walks =
        !up &&
        _left == null &&
        widget.here &&
        s.running &&
        settled == Arrive.settled &&
        !reduceMotion(context);
    walks ? _setOff(s) : _arrive();
    _snail = GlobalKey();
  }

  static Duration _seconds(double t) =>
      Duration(milliseconds: (t * 1000).round());

  void _setOff(SampleState s) {
    final page = _key.currentContext!.findRenderObject()! as RenderBox;
    final path = _box(_snail, page);
    final scroll = PrimaryScrollController.of(context);
    final scrolled = scroll.hasClients ? scroll.offset : 0.0;
    final now = _snail.currentState!.now;
    _left = (
      key: _key,
      page: _page,
      snail: (
        path: path.translate(0, -path.bottom),
        place: now.place,
        mood: now.mood,
        goesOn: _goesOn,
        into: _into,
      ),
      height: path.bottom,
      scrolled: scrolled,
    );
    _held = scrolled;
    _set = (progress: s.progress, more: _more(s));
    _hurried = false;
    _key = GlobalKey();
    _walk
      ..value = 0
      ..animateTo(StrandWalk.seconds, duration: _seconds(StrandWalk.seconds));
    if (scrolled == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (scroll.hasClients) scroll.jumpTo(0);
      setState(() => _held = 0);
    });
  }

  static Rect _box(GlobalKey key, RenderBox page) {
    final box = key.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero, ancestor: page) & box.size;
  }

  @override
  void didUpdateWidget(StrandToday old) {
    super.didUpdateWidget(old);
    // Nobody is watching it any more.
    if (!widget.here) _arrive();
  }

  VoidCallback? _seen;
  bool _opened = false;
  bool _undo = false;
  Timer? _hide;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow(SampleScope.of(context));
    final undo = SampleScope.of(context).undo;
    if (identical(undo, _seen)) {
      _opened = true;
      return;
    }
    _seen = undo;
    // Opening the app again is too late to offer it.
    _undo = undo != null && _opened;
    _hide?.cancel();
    // It may go away because the list of steps can always undo a step too.
    if (_undo && !MediaQuery.accessibleNavigationOf(context)) {
      _hide = Timer(const Duration(seconds: 6), () {
        setState(() => _undo = false);
      });
    }
    _opened = true;
  }

  @override
  void dispose() {
    _hide?.cancel();
    _walk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
    final next = s.busy ? null : s.next;
    final rest = [
      for (final item in s.all(Section.today))
        if (item != next && !item.done) item,
    ];
    // The row after the first one shows its top half, so that the day is seen
    // to go on. The room is the same whatever fills it, or the snail would move.
    final room = StrandRow.height(context) * 1.65;
    final left = _left;
    // The page the snail is leaving takes that room until it arrives.
    final behind = left == null ? s.behind : const <AgendaItem>[];
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final first = next ?? rest.firstOrNull;
                  _goesOn = first != null;
                  _into = OnThread.into(StrandRow.seed(first));
                  _page = (
                    head: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OnThread(
                          below: _trail,
                          child: SizedBox(
                            height: ((box.maxHeight - 560) * .25).clamp(0, 40),
                          ),
                        ),
                        if (s.busy) _step(s, _trail) else _rest(s),
                      ],
                    ),
                    below: [
                      if (next != null) _suggestion(s, next, rest.firstOrNull),
                      for (final (i, item) in rest.indexed)
                        StrandRow(
                          item,
                          key: ObjectKey(item),
                          lag: Arrive.detour,
                          when: item.time == null
                              ? null
                              : context.hour(item.time!),
                          before: i == 0 ? next : rest[i - 1],
                          after: rest.elementAtOrNull(i + 1),
                          last: i == rest.length - 1,
                          onTap: () => _open(item),
                        ),
                    ],
                  );
                  final height = math.max(0.0, box.maxHeight - room);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRect(
                        clipBehavior: left == null ? Clip.none : Clip.hardEdge,
                        child: CustomScrollView(
                          // What is finished grows upwards from here, so it never
                          // moves the step.
                          center: _here,
                          slivers: [
                            SliverList.list(
                              children: [
                                for (final (i, item) in behind.indexed)
                                  StrandRow(
                                    item,
                                    key: i == 0 ? _latest : ObjectKey(item),
                                    walked: true,
                                    tied: i > 0,
                                    onTap: () => _open(item),
                                  ),
                              ],
                            ),
                            SliverToBoxAdapter(
                              key: _here,
                              child: AnimatedBuilder(
                                animation: _walk,
                                builder: (context, pages) =>
                                    Transform.translate(
                                      offset: Offset(0, switch (left) {
                                        null => 0,
                                        final left =>
                                          (left.height - left.scrolled) *
                                                  (1 -
                                                      StrandWalk.page(
                                                        _walk.value,
                                                      )) +
                                              _held,
                                      }),
                                      child: pages,
                                    ),
                                child: Stack(
                                  fit: StackFit.passthrough,
                                  clipBehavior: Clip.none,
                                  children: [
                                    if (left != null)
                                      _sheet(
                                        left.key,
                                        left.page,
                                        height,
                                        const SizedBox.expand(),
                                        top: -left.height,
                                      ),
                                    _sheet(_key, _page, height, _path(s)),
                                    if (left != null)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: CustomPaint(
                                            painter: StrandWalk(
                                              StrandColors.of(context),
                                              clock: _walk,
                                              from: left.snail,
                                              to: () => _box(
                                                _snail,
                                                _key.currentContext!
                                                        .findRenderObject()!
                                                    as RenderBox,
                                              ),
                                              into: _into,
                                              place: (
                                                front: _set!.progress,
                                                shell: _set!.progress,
                                                loop: _set!.more ? 1 : 0,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (left != null)
                        Align(
                          alignment: Alignment.topCenter,
                          child: StrandVeil(
                            _walk.drive(
                              Animatable.fromCallback(StrandWalk.veil),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              _knot(behind.firstOrNull),
            ],
          ),
        ),
        SizedBox(
          height: MediaQuery.paddingOf(context).bottom - StrandDock.above,
        ),
      ],
    );
  }

  /// The knot of the last thing finished. While its row is out of sight it stays
  /// at the top of the thread, to say that there is something further up.
  Widget _knot(AgendaItem? item) {
    final scroll = PrimaryScrollController.of(context);
    return IgnorePointer(
      child: ClipRect(
        child: AnimatedBuilder(
          animation: scroll,
          builder: (context, _) {
            final offset = scroll.hasClients ? scroll.offset : 0.0;
            final row = _latest.currentContext?.findRenderObject();
            final up = row is RenderBox && row.hasSize
                ? row.size.height - StrandRow.middle(context)
                : double.infinity;
            return OnThread(
              above: Strand.none,
              below: Strand.none,
              knot: item == null || item.removed ? Knot.none : Knot.done,
              knotY: offset < 0
                  ? math.max(_peek, -offset - up)
                  : _peek - offset,
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }

  static const _peek = 14.0;

  /// While the snail walks here, the thread is drawn as it goes.
  Strand get _trail => _left == null ? Strand.done : Strand.none;

  /// One page. With a [top] it is the one being left, on its way out.
  Widget _sheet(
    GlobalKey key,
    _Page page,
    double height,
    Widget path, {
    double? top,
  }) {
    final leaves = top != null;
    final shown = _left == null
        ? kAlwaysCompleteAnimation
        : _walk.drive(Animatable.fromCallback(StrandWalk.shown));
    return Positioned(
      key: key,
      top: top,
      left: leaves ? 0 : null,
      right: leaves ? 0 : null,
      child: IgnorePointer(
        ignoring: leaves,
        child: ExcludeSemantics(
          excluding: leaves,
          child: FadeTransition(
            opacity: leaves ? kAlwaysCompleteAnimation : shown,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: height),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        page.head,
                        // Measured from the bottom, so the snail stays on the
                        // same ground whatever the step above it says.
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: SnailPath.minHeight,
                            ),
                            child: path,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                FadeTransition(
                  opacity: leaves
                      ? ReverseAnimation(shown)
                      : kAlwaysCompleteAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: page.below,
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Starting it brings it up here, so the page goes back to its top.
  void _open(AgendaItem item) => openStrandTask(
    context,
    item,
    openToday: () {
      final scroll = PrimaryScrollController.of(context);
      if (scroll.hasClients) scroll.jumpTo(0);
    },
  );

  /// When the snail does not walk to another task, its path changes in place.
  Widget _path(SampleState s) => AnimatedSwitcher(
    duration: motion(context, Motion.swap),
    layoutBuilder: (current, previous) =>
        Stack(fit: StackFit.expand, children: [...previous, ?current]),
    child: SnailPath(
      key: _snail,
      away: _left != null,
      awake: _set != null || s.running,
      progress: _set?.progress ?? s.progress,
      step: _set == null ? s.undo : null,
      more: _set?.more ?? _more(s),
      goesOn: _goesOn,
      into: _into,
    ),
  );

  Widget _step(SampleState s, Strand strand) {
    final c = StrandColors.of(context);
    final title = context.tr(s.taskTitle);
    final label = s.steps.length > 1
        ? context.tr('{0}, {1} of {2}', [
            title,
            s.currentIndex + 1,
            s.steps.length,
          ])
        : s.taskTitle == s.nextStep
        ? null
        : title;
    return OnThread(
      below: strand,
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Says where you are and what is next. All of it opens the task.
          Semantics(
            button: true,
            child: InkWell(
              onTap: () => _open(s.current),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(hang, 10, edge, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: _opens(label, c),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextSwap(
                            context.tr(s.nextStep),
                            style: strandType(
                              32,
                              weight: 660,
                              height: 1.2,
                              spacing: -.2,
                            ),
                          ),
                        ),
                        if (label == null) const StrandOpens(line: 32 * 1.2),
                      ],
                    ),
                    if (s.note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          context.tr(s.note),
                          style: strandType(17, color: c.quiet),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(hang, 0, edge, 0),
            child: Wrap(
              spacing: 10,
              children: [
                StrandSmallButton(
                  label: context.tr('I’m stuck'),
                  onTap: () => showStrandUnstuck(context),
                ),
                _undoButton(s),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The line above a title that opens its task.
  Widget _opens(String text, StrandColors c) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Flexible(
        child: Text(text, style: strandType(17, weight: 600, color: c.mark)),
      ),
      const SizedBox(width: 3),
      const StrandOpens(line: 17 * 1.4),
    ],
  );

  /// Between one task and the next.
  Widget _rest(SampleState s) => OnThread(
    padding: const EdgeInsets.only(top: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: s.finished,
          child: InkWell(
            onTap: s.finished ? () => _open(s.current) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(hang, 10, edge, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (s.finished)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: _opens(
                        context.tr('Finished'),
                        StrandColors.of(context),
                      ),
                    ),
                  Text(
                    context.tr(
                      s.finished ? s.taskTitle : 'Nothing in progress',
                    ),
                    style: strandType(
                      32,
                      weight: 660,
                      height: 1.2,
                      spacing: -.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: hang),
          child: Align(alignment: Alignment.centerLeft, child: _undoButton(s)),
        ),
      ],
    ),
  );

  Widget _undoButton(SampleState s) => Visibility(
    visible: _undo,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: StrandSmallButton(
      label: context.tr('Undo'),
      onTap: () => s.undo?.call(),
    ),
  );

  static const _line = 52.0;

  /// One thing to go on with, when nothing is in progress.
  Widget _suggestion(SampleState s, AgendaItem next, AgendaItem? after) {
    final c = StrandColors.of(context);
    return OnThread(
      lag: Arrive.detour,
      above: Strand.ahead,
      below: after == null ? Strand.none : Strand.ahead,
      knot: next.timed ? Knot.time : Knot.ahead,
      knotY: _line / 2,
      seed: next.seed,
      after: StrandRow.seed(after),
      padding: const EdgeInsets.fromLTRB(hang, 0, edge, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _line),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    next.timed
                        ? context.tr('Next, at {0}', [context.hour(next.time!)])
                        : context.tr('Next'),
                    style: strandType(16.5, weight: 520, color: c.quiet),
                  ),
                ),
                if (s.picks.isNotEmpty)
                  StrandSmallButton(
                    label: context.tr('Choose another'),
                    onTap: () =>
                        strandPush<void>(context, const StrandOverwhelmed()),
                  ),
              ],
            ),
          ),
          TextSwap(
            context.tr(next.title),
            style: strandType(22, weight: 640, height: 1.25),
          ),
        ],
      ),
    );
  }
}
