import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import '../../prototype/welcomed.dart';
import 'strand_language.dart';
import 'strand_shell.dart';
import 'strand_opening.dart';
import 'strand_snail.dart';
import 'strand_style.dart';

/// First launch. The three pages are one snail, stretched: its head is the step
/// in front of you, its back carries your thoughts, its shell keeps your place.
/// It then draws together and sits on the card where the first step is written.
class StrandWelcome extends StatefulWidget {
  const StrandWelcome({super.key, this.page, this.firstStep = false});

  /// Starts on this page, without the opening.
  final int? page;
  final bool firstStep;

  @override
  State<StrandWelcome> createState() => _StrandWelcomeState();
}

class _StrandWelcomeState extends State<StrandWelcome>
    with TickerProviderStateMixin {
  static const _pages = [
    ('One step at a time', 'You only see what comes now.\nThe rest can wait.'),
    (
      'Set distractions aside',
      'Something crossed your mind?\nNote it and carry on.',
    ),
    (
      'Return to your thread',
      'If you close the app, your step waits where you left it.',
    ),
  ];

  /// The name lands first; the pages follow [_named] seconds in.
  static const _named = 1.0;
  static const _openSeconds = 5.7;

  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5700),
    value: widget.page == null ? 0 : 1,
  );
  late final _drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
    value: (widget.page ?? 0) > 0 ? 1 : 0,
  );
  late final _close = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
    value: widget.firstStep ? 1 : 0,
  );

  /// Waits before showing that the pages move sideways.
  late final _pause = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  late final _pager = PageController(initialPage: widget.page ?? 0);
  late final _all = Listenable.merge([_open, _drop, _close, _pager]);
  late int _page = widget.page ?? 0;
  late bool _writing = widget.firstStep;

  final _field = TextEditingController();
  final _focus = FocusNode();

  bool get _last => _page == _pages.length - 1;

  double get _at => _pager.hasClients && _pager.position.hasContentDimensions
      ? _pager.page ?? _page.toDouble()
      : _page.toDouble();

  @override
  void initState() {
    super.initState();
    if (widget.page == null) _begin();
  }

  Future<void> _begin() async {
    await afterLaunch();
    if (!mounted) return;
    if (reduceMotion(context)) {
      _open.value = 1;
      return;
    }
    _open.addStatusListener((status) {
      if (status.isCompleted) _nudge();
    });
    unawaited(_open.forward());
  }

  /// Once, and only if nobody has moved yet, the page leans towards the next
  /// one and comes back.
  Future<void> _nudge() async {
    await _pause.forward().orCancel.catchError((_) {});
    bool resting() =>
        mounted && !_writing && !_pager.position.isScrollingNotifier.value;
    if (!resting() || _pager.offset != 0) return;
    final lean = _pager.position.viewportDimension * .16;
    await _pager.animateTo(
      lean,
      duration: Motion.resize,
      curve: Curves.easeOutCubic,
    );
    if (!resting() || (_pager.offset - lean).abs() > 1) return;
    await _pager.animateTo(
      0,
      duration: const Duration(milliseconds: 600),
      curve: travel,
    );
  }

  /// Nobody has to sit through the opening: a tap goes to the first page.
  void _hurry() {
    if (!_open.isAnimating) return;
    _open.animateTo(1, duration: Motion.resize, curve: Curves.easeOut);
  }

  void _go(int page) {
    if (reduceMotion(context)) return _pager.jumpToPage(page);
    _pager.animateToPage(
      page,
      duration: Duration(milliseconds: page == 2 ? 1500 : 900),
      curve: page == 2 ? Curves.easeInOutCubic : travel,
    );
  }

  void _arrived(int page) {
    setState(() => _page = page);
    if (page == 0 || _drop.value > 0) return;
    reduceMotion(context) || page == 2 ? _drop.value = 1 : _drop.forward();
  }

  Future<void> _write() async {
    setState(() => _writing = true);
    if (reduceMotion(context)) {
      _close.value = 1;
    } else {
      await _close.forward().orCancel.catchError((_) {});
    }
    if (mounted) _focus.requestFocus();
  }

  void _start() {
    final step = _field.text.trim();
    if (step.isEmpty) return _focus.requestFocus();
    SampleScope.of(context).beginWith(step);
    _leave();
  }

  void _leave() {
    unawaited(setWelcomed());
    // Without a step of their own, the tutorial waits in Today.
    final s = SampleScope.of(context);
    if (s.agenda.isEmpty) s.teach();
    _focus.unfocus();
    Navigator.of(context).pushReplacement(fadeTo(context, const StrandShell()));
  }

  @override
  void dispose() {
    _open.dispose();
    _pause.dispose();
    _drop.dispose();
    _close.dispose();
    _pager.dispose();
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _page == 0 && !_writing,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop || _close.isAnimating) return;
      if (_writing) {
        _focus.unfocus();
        setState(() => _writing = false);
        reduceMotion(context) ? _close.value = 0 : _close.reverse();
      } else {
        _go(_page - 1);
      }
    },
    child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(
        builder: (context, box) {
          final stage = Stage(box.biggest, MediaQuery.viewPaddingOf(context));
          return AnimatedBuilder(
            animation: _all,
            builder: (context, _) => _scene(context, stage),
          );
        },
      ),
    ),
  );

  Widget _scene(BuildContext context, Stage s) {
    final c = StrandColors.of(context);
    final opened = _open.value * _openSeconds;
    final t = opened - _named;
    final p = _at;
    final close = travel.transform(_close.value);
    final f = s.f, w = s.size.width;

    // Lift the form when the keyboard would cover its button.
    final textScale = MediaQuery.textScalerOf(context).scale(20) / 20;
    final cardHeight = 110 + 161 * textScale;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final lift = keyboard == 0
        ? 0.0
        : (s.formTop + cardHeight + 16 - (s.size.height - keyboard)).clamp(
            0.0,
            s.formTop - s.pad.top - 8,
          );
    final formTop = s.formTop - lift * close;

    // The snail stretches across all three pages, then draws together again.
    final stretch = travel.transform(span(t, 1.9, 2.9));
    final rest = s.opening(opened);
    final scale = mix(mix(rest.scale, s.scale, stretch), s.formScale, close);
    final formX = s.formLeft + s.formWidth - 16 - Snail.width * s.formScale;
    final x = mix(mix(rest.x, s.left + 40 * f, stretch) - p * w, formX, close);
    final shellX = mix(
      mix(rest.x + rest.shellAt * rest.scale, 2 * w + s.shell, stretch) - p * w,
      formX + Snail.shellX * s.formScale,
      close,
    );
    final look =
        Motion.ease.transform(span(t, 3.2, 3.7)) -
        travel.transform(span(t, 4.1, 4.7));
    const arrivals = [.69, .83, .97];
    var swell = 0.0;
    for (final a in arrivals) {
      swell += .07 * math.sin(math.pi * span(p - 1, a - .1, a + .03));
    }
    final pose = SnailPose(
      x: x,
      ground: mix(mix(rest.ground, s.ground, stretch), formTop + 1, close),
      scale: scale,
      shellAt: (shellX - x) / scale,
      grow: rest.grow,
      head: rest.head,
      tilt: rest.tilt + .15 * look,
      swell: rest.swell + swell,
    );

    final chrome = span(t, 3, 3.4) * (1 - span(_close.value, 0, .27));
    return Stack(
      children: [
        // Decoration: the page text says the same in words.
        Positioned.fill(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: MediaQuery.withNoTextScaling(
                child: Stack(
                  children: [
                    ..._firstPage(c, s, t, p, 1 - span(_close.value, 0, .25)),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: SnailPainter(
                          c,
                          pose,
                          name: opened,
                          nameOpacity: 1 - span(t, 1.75, 2.05),
                        ),
                      ),
                    ),
                    ..._thoughts(c, s, p, 1 - span(_close.value, 0, .25)),
                  ],
                ),
              ),
            ),
          ),
        ),
        IgnorePointer(
          ignoring: _writing || t < 2.9,
          child: ExcludeSemantics(
            excluding: _writing,
            child: PageView(
              controller: _pager,
              onPageChanged: _arrived,
              children: [
                for (final (i, page) in _pages.indexed)
                  _text(context, s, page, i, t, p),
              ],
            ),
          ),
        ),
        if (t < 2.9)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _hurry,
            ),
          ),
        if (!_writing) ..._systemEdges(context, s),
        _card(context, s, formTop, close, p),
        if (chrome > 0)
          Opacity(
            opacity: chrome,
            child: IgnorePointer(
              ignoring: _writing || chrome < 1,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Flexible(child: StrandLanguageButton()),
                          // Keeps its place so the row does not jump.
                          Visibility.maintain(
                            visible: !_last,
                            child: StrandSmallButton(
                              label: context.tr('Skip'),
                              onTap: _write,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      _progress(context, p),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: StrandButton(
                          label: context.tr(
                            _last ? 'Take my first step' : 'Continue',
                          ),
                          onTap: _last ? _write : () => _go(_page + 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (_writing && _close.isCompleted && lift == 0)
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: StrandSmallButton(
                  label: context.tr('Not now'),
                  onTap: _leave,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Height of the button and the space around it.
  static const _controls = 84.0;

  double _progressHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(22) + 18;

  /// Leaving the app starts at the edges of the screen. A finger that drifts
  /// sideways on the way must not turn the page.
  List<Widget> _systemEdges(BuildContext context, Stage s) {
    final edges = MediaQuery.systemGestureInsetsOf(context);
    const still = AbsorbPointer(child: SizedBox.expand());
    return [
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: _controls + s.pad.bottom,
        child: still,
      ),
      Positioned(left: 0, top: 0, bottom: 0, width: edges.left, child: still),
      Positioned(right: 0, top: 0, bottom: 0, width: edges.right, child: still),
    ];
  }

  /// Where you are, and on the first page, how to move. The titles say the page
  /// number to screen readers.
  Widget _progress(BuildContext context, double p) {
    final c = StrandColors.of(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Container(
          height: _progressHeight(context),
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
          child: Row(
            children: [
              for (var i = 0; i < _pages.length; i++)
                () {
                  final here = (1 - (i - p).abs()).clamp(0.0, 1.0);
                  return Container(
                    width: mix(8, 26, here),
                    height: 8,
                    margin: const EdgeInsets.only(right: 7),
                    decoration: BoxDecoration(
                      color: Color.lerp(
                        c.quiet.withValues(alpha: .45),
                        c.mark,
                        here,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }(),
              const SizedBox(width: 7),
              Flexible(
                child: Opacity(
                  opacity: 1 - span(p, .2, .6),
                  child: Text(
                    context.tr('Swipe to see more'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: strandType(
                      16,
                      weight: 520,
                      height: 1.3,
                      color: c.quiet,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _text(
    BuildContext context,
    Stage s,
    (String, String) page,
    int i,
    double t,
    double p,
  ) {
    final c = StrandColors.of(context);
    final enter = i == 0 ? Motion.ease.transform(span(t, 2.6, 3.3)) : 1.0;
    final opacity =
        (1 - (i - p).abs() * 1.7).clamp(0.0, 1.0) *
        enter *
        (1 - span(_close.value, 0, .27));
    return Opacity(
      opacity: opacity,
      child: Padding(
        padding: EdgeInsets.only(
          top: s.ground + 34 * s.f + 18 * (1 - enter),
          bottom: _controls + _progressHeight(context) + s.pad.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                label:
                    '${context.tr(page.$1)}. '
                    '${context.tr('Page {0} of {1}', [i + 1, _pages.length])}',
                excludeSemantics: true,
                child: Text(
                  context.tr(page.$1),
                  style: strandType(
                    32,
                    weight: 680,
                    height: 1.14,
                    spacing: -.3,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(page.$2),
                style: strandType(18.5, height: 1.42, color: c.quiet),
              ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _paper(StrandColors c, {Color? color, bool shadow = true}) =>
      BoxDecoration(
        color: color ?? c.raised,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.rim),
        boxShadow: [
          if (shadow)
            const BoxShadow(
              color: Color(0x1415201B),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
        ],
      );

  /// One card lands on the snail's back. Those behind it step out of sight.
  List<Widget> _firstPage(
    StrandColors c,
    Stage s,
    double t,
    double p,
    double opacity,
  ) {
    if (p >= 1 || t < 2.9 || opacity == 0) return const [];
    final f = s.f;
    final x = s.left - p * s.size.width;
    final settled = s.ground - 111 * f;
    final top = mix(
      -110 * f,
      settled,
      Motion.ease.transform(span(t, 2.9, 3.6)),
    );
    final behind =
        span(t, 3.2, 3.5) * (1 - travel.transform(span(t, 4.1, 4.7)));
    return [
      if (behind > 0)
        for (final (dx, dy, width, amount) in [
          (171.0, 28.0, 180.0, .7),
          (160.0, 15.0, 202.0, .35),
        ])
          Positioned(
            left: x + dx * f,
            top: settled - dy * behind * f,
            width: width * f,
            height: 60 * f,
            child: Opacity(
              opacity: behind * opacity,
              child: DecoratedBox(
                decoration: _paper(
                  c,
                  color: Color.lerp(c.raised, c.rule, amount),
                  shadow: false,
                ),
              ),
            ),
          ),
      Positioned(
        left: x + 150 * f,
        top: top,
        width: 222 * f,
        height: 78 * f,
        child: Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: _paper(c),
            child: _StepLabel('Now', scale: f, inset: 18),
          ),
        ),
      ),
    ];
  }

  /// Thoughts land on the back and ride along the thread into the shell.
  List<Widget> _thoughts(StrandColors c, Stage s, double p, double opacity) {
    if (_drop.value == 0 || p >= 2 || opacity == 0) return const [];
    final f = s.f, w = s.size.width;
    final time = _drop.value * 1.5;
    return [
      for (final (text, x, up, at, leave) in [
        ('Reply to Ana', 270.0, 0.0, .35, 0.0),
        ('Buy milk', 92.0, 0.0, 0.0, .14),
        ('Find that song', 184.0, 48.0, .75, .28),
      ])
        if (time > at)
          () {
            final fall = pop(span(time, at, at + .55));
            final go = travel.transform(span(p - 1, leave, leave + .7));
            final into = span(go, .86, 1);
            final settle = fall < 1 ? fall : 1 + (fall - 1) * .12;
            final y = mix(
              mix(
                mix(-60 * f, s.ground - (46 + up) * f, settle),
                s.ground - 46 * f,
                span(p - 1, 0, .35),
              ),
              s.ground - 90 * f,
              into,
            );
            final cx = mix(w + s.left + x * f, 2 * w + s.shell, go) - p * w;
            return Positioned(
              left: cx,
              top: y,
              child: FractionalTranslation(
                translation: const Offset(-.5, -.5),
                child: Opacity(
                  opacity: opacity * (1 - span(into, .6, 1)),
                  child: Transform.scale(
                    scale: mix(1, .15, into),
                    child: Container(
                      height: 44 * f,
                      padding: EdgeInsets.symmetric(horizontal: 18 * f),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.branch,
                        borderRadius: BorderRadius.circular(22 * f),
                      ),
                      child: Text(
                        context.tr(text),
                        style: strandType(
                          17 * f,
                          weight: 600,
                          height: 1.2,
                          color: c.ground.withValues(
                            alpha: 1 - span(into, 0, .25),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }(),
    ];
  }

  /// "You left off here" on the last page, which opens into the first step.
  Widget _card(
    BuildContext context,
    Stage s,
    double formTop,
    double close,
    double p,
  ) {
    final c = StrandColors.of(context);
    final f = s.f;
    final here = span(p, 1.9, 2);
    final form = span(close, .42, .77);
    final opacity = math.max(here, span(close, .15, .5));
    if (opacity == 0) return const SizedBox.shrink();
    final small = Size(194 * f, 74 * f);
    return Positioned(
      left: mix(
        s.left + 12 * f + (2 - p) * s.size.width * .3,
        s.formLeft,
        close,
      ),
      top: mix(s.ground - 107 * f + 14 * (1 - here), formTop, close),
      child: Opacity(
        opacity: opacity,
        child: IgnorePointer(
          ignoring: !_close.isCompleted,
          child: DecoratedBox(
            decoration: _paper(c),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  _Unfold(
                    from: small,
                    t: close,
                    child: SizedBox(
                      width: s.formWidth,
                      child: ExcludeSemantics(
                        excluding: !_writing,
                        child: ExcludeFocus(
                          excluding: !_writing,
                          child: Opacity(opacity: form, child: _form(context)),
                        ),
                      ),
                    ),
                  ),
                  if (close < .5)
                    Positioned(
                      left: 0,
                      top: 0,
                      width: small.width,
                      height: small.height,
                      child: ExcludeSemantics(
                        child: MediaQuery.withNoTextScaling(
                          child: Opacity(
                            opacity: 1 - span(close, .05, .42),
                            child: _StepLabel(
                              'You left off here',
                              scale: f,
                              inset: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final c = StrandColors.of(context);
    OutlineInputBorder border(double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c.mark, width: width),
    );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              context.tr('What is your first step?'),
              style: strandType(24, weight: 680, height: 1.2),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _field,
            focusNode: _focus,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _start(),
            style: strandType(18, weight: 560, height: 1.3, color: c.ink),
            decoration: InputDecoration(
              hintText: context.tr('For example: open the book'),
              hintStyle: strandType(18, height: 1.3, color: c.quiet),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              enabledBorder: border(1.5),
              focusedBorder: border(2),
            ),
          ),
          const SizedBox(height: 14),
          StrandButton(label: context.tr('Start'), onTap: _start),
          const SizedBox(height: 14),
          Text(
            context.tr('What you write stays on your phone.'),
            textAlign: TextAlign.center,
            style: strandType(15.5, height: 1.35, color: c.quiet),
          ),
        ],
      ),
    );
  }
}

class _StepLabel extends StatelessWidget {
  const _StepLabel(this.label, {required this.scale, required this.inset});
  final String label;
  final double scale, inset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: inset * scale),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(label),
          maxLines: 1,
          style: strandType(
            14.5 * scale,
            weight: 640,
            height: 1.25,
            color: StrandColors.of(context).mark,
          ),
        ),
        SizedBox(height: 3 * scale),
        Text(
          context.tr('Open the document'),
          maxLines: 1,
          style: strandType(17.5 * scale, weight: 680, height: 1.25),
        ),
      ],
    ),
  );
}

/// Reveals [child] from its top left corner, starting at the size [from].
class _Unfold extends SingleChildRenderObjectWidget {
  const _Unfold({required this.from, required this.t, super.child});
  final Size from;
  final double t;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderUnfold(from, t);

  @override
  void updateRenderObject(BuildContext context, _RenderUnfold r) => r
    ..from = from
    ..t = t;
}

class _RenderUnfold extends RenderShiftedBox {
  _RenderUnfold(this._from, this._t) : super(null);

  Size _from;
  set from(Size v) {
    if (v == _from) return;
    _from = v;
    markNeedsLayout();
  }

  double _t;
  set t(double v) {
    if (v == _t) return;
    _t = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    child!.layout(const BoxConstraints(), parentUsesSize: true);
    (child!.parentData! as BoxParentData).offset = Offset.zero;
    size = constraints.constrain(Size.lerp(_from, child!.size, _t)!);
  }
}
