import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_flow.dart';
import 'strand_icons.dart';
import 'strand_style.dart';

/// The one piece at the bottom of the app: the step you are on, the three
/// places, and a way to write something down. Each keeps its position, so the
/// hand learns it once.
class StrandDock extends StatelessWidget {
  const StrandDock({super.key, required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  /// Room over the piece, where lists fade out.
  static const above = 14.0;
  static const side = 12.0;
  static const maxWidth = 560.0;

  static const _row = 60.0;
  static const _pad = 8.0;
  static const _outer = 30.0;
  static const _inner = _outer - _pad;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;

    return Stack(
      children: [
        // Lists dissolve before they reach the piece.
        Positioned.fill(
          child: IgnorePointer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.ground.withValues(alpha: 0), c.ground],
                    ),
                  ),
                ),
                Expanded(child: ColoredBox(color: c.ground)),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            side,
            above,
            side,
            math.max(12, inset + (isIOS(context) ? -8 : 2)),
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxWidth),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: c.raised,
                  borderRadius: BorderRadius.circular(_outer),
                  border: Border.all(color: c.rim),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A15201B),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(_pad),
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Action(index: index, onSelect: onSelect),
                      const SizedBox(height: _pad),
                      Row(
                        children: [
                          Expanded(
                            child: _Places(
                              index: index,
                              onSelect: onSelect,
                              things: s.agenda.length,
                              unseen: s.unseen,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const _CaptureButton(),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The main action. It follows the task, always in the same spot.
class _Action extends StatefulWidget {
  const _Action({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  @override
  State<_Action> createState() => _ActionState();
}

class _ActionState extends State<_Action> {
  Timer? _rest;

  /// "Step done" takes the place of "Resume", so a double tap could finish a
  /// step nobody has started. Ignore a tap that comes right after another.
  void _act(VoidCallback action) {
    if (_rest?.isActive ?? false) return;
    _rest = Timer(const Duration(milliseconds: 600), () {});
    action();
  }

  @override
  void dispose() {
    _rest?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
    final next = s.next;

    Widget main(String label, IconData? icon, VoidCallback action) =>
        StrandButton(
          key: ValueKey(label),
          label: context.tr(label),
          icon: icon,
          radius: StrandDock._inner,
          onTap: () => _act(action),
        );

    final Widget child;
    if (widget.index != 0) {
      child = _Step(
        onTap: () => _act(() {
          if (s.busy) s.start();
          widget.onSelect(0);
        }),
      );
    } else if (!s.busy) {
      child = next == null
          ? s.agenda.any((item) => !item.done && !item.removed)
                ? main('Go to Agenda', null, () => widget.onSelect(1))
                : main(
                    'Write something down',
                    null,
                    () => showStrandCapture(context),
                  )
          : main('Start', PIcon.play(context), () => s.begin(next));
    } else if (s.running) {
      child = Row(
        key: const ValueKey('running'),
        children: [
          Expanded(
            child: main('Step done', PIcon.check(context), s.completeStep),
          ),
          const SizedBox(width: 6),
          _Square(
            label: 'Pause',
            color: StrandColors.of(context).wash,
            onTap: () => _act(s.pause),
            child: Icon(
              PIcon.pause(context),
              size: 26,
              color: StrandColors.of(context).mark,
            ),
          ),
        ],
      );
    } else {
      child = main('Resume', PIcon.play(context), s.start);
    }
    return Relay(alignment: Alignment.center, child: child);
  }
}

/// The task, on the places that are not about it. It leads back to Today.
class _Step extends StatelessWidget {
  const _Step({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final paused = s.busy && !s.running;
    final (state, text) = switch (s) {
      _ when paused => ('Paused', s.nextStep),
      _ when s.running => ('Now', s.nextStep),
      _ when s.finished => ('Finished', s.taskTitle),
      _ => ('Now', 'Nothing in progress'),
    };
    return Semantics(
      button: true,
      label:
          '${context.tr(state)}: ${context.tr(text)}. '
          '${context.tr(paused ? 'Resume' : 'Back to Today')}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StrandDock._inner),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: StrandDock._row),
          child: Padding(
            // Lines the round button up with the capture button below it.
            padding: const EdgeInsets.only(left: 12, right: 7),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(state),
                        style: strandType(
                          13.5,
                          weight: 600,
                          height: 1.2,
                          color: c.mark,
                        ),
                      ),
                      Text(
                        context.tr(text),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: strandType(16, weight: 620, height: 1.25),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: paused ? c.action : c.wash,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    paused ? PIcon.play(context) : PIcon.forward(context),
                    size: 23,
                    color: paused ? c.onAction : c.mark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Places extends StatelessWidget {
  const _Places({
    required this.index,
    required this.onSelect,
    required this.things,
    required this.unseen,
  });
  final int index;
  final ValueChanged<int> onSelect;

  /// How many things there are to do. Agenda answers when one is added.
  final int things;

  /// A reminder came and nobody has looked.
  final bool unseen;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final radius = BorderRadius.circular(StrandDock._inner);

    Widget place(int i, String name, StrandGlyph glyph) {
      final on = i == index;
      final color = on ? c.mark : c.quiet;
      final label = context.tr(name);
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: glyph == StrandGlyph.reminders && unseen
              ? context.tr('{0}, something new', [label])
              : label,
          excludeSemantics: true,
          child: InkWell(
            onTap: () => onSelect(i),
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: StrandDock._row),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Swell(
                    things: glyph == StrandGlyph.agenda ? things : 0,
                    child: StrandIcon(
                      glyph,
                      color: color,
                      bold: on,
                      dot: glyph == StrandGlyph.reminders && unseen && !on
                          ? c.raised
                          : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: strandType(
                      13,
                      weight: on ? 680 : 560,
                      height: 1.2,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Three labels share one row, so they grow less than reading text.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: motion(context, Motion.swap),
              curve: Motion.ease,
              alignment: AlignmentDirectional(index - 1, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / 3,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.wash,
                    borderRadius: radius,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              place(0, 'Today', StrandGlyph.today),
              place(1, 'Agenda', StrandGlyph.agenda),
              place(2, 'Reminders', StrandGlyph.reminders),
            ],
          ),
        ],
      ),
    );
  }
}

/// Swells once when there is one more of [things].
class _Swell extends StatefulWidget {
  const _Swell({required this.things, required this.child});
  final int things;
  final Widget child;

  @override
  State<_Swell> createState() => _SwellState();
}

class _SwellState extends State<_Swell> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didUpdateWidget(_Swell old) {
    super.didUpdateWidget(old);
    if (widget.things > old.things && !reduceMotion(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _c.drive(
      Animatable.fromCallback((t) => 1 + .2 * math.sin(math.pi * t)),
    ),
    child: widget.child,
  );
}

/// Softer than the step's own button, which stays the main action.
class _CaptureButton extends StatelessWidget {
  const _CaptureButton();

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return _Square(
      label: 'Write something down',
      color: c.branchWash,
      onTap: () => showStrandCapture(context),
      child: StrandIcon(StrandGlyph.add, size: 28, color: c.branch),
    );
  }
}

class _Square extends StatelessWidget {
  const _Square({
    required this.label,
    required this.color,
    required this.onTap,
    required this.child,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(StrandDock._inner);
    return PressDip(
      scale: .95,
      child: Semantics(
        button: true,
        label: context.tr(label),
        child: Material(
          color: color,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: SizedBox.square(
              dimension: StrandDock._row,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
