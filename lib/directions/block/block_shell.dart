import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/y_mark.dart';
import 'block_flow.dart';
import 'block_settings.dart';
import 'block_style.dart';

class BlockShell extends StatefulWidget {
  const BlockShell({
    super.key,
    this.tab = 0,
    this.focus = false,
    this.open = BlockOpen.none,
  });
  final int tab;
  final bool focus;
  final BlockOpen open;

  @override
  State<BlockShell> createState() => _BlockShellState();
}

enum _Size { bar, half, full }

class _BlockShellState extends State<BlockShell> {
  late int tab = widget.tab;
  late bool focus = widget.focus;

  /// Room for a label and two lines of the step at the user's text size.
  static double barHeightOf(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    return 28 + scale.scale(13.5) * 1.2 + scale.scale(19.5) * 1.06 * 2;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (widget.focus) SampleScope.of(context).start();
      // The keyboard only opens once the window itself has focus.
      if (widget.open != BlockOpen.none) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
      }
      if (widget.open == BlockOpen.capture) await showBlockCapture(context);
      if (widget.open == BlockOpen.unstuck && mounted) {
        await showBlockUnstuck(context);
      }
    });
  }

  void grow() {
    SampleScope.of(context).start();
    setState(() => focus = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final tone = c.tone(s);
    final screen = MediaQuery.sizeOf(context).height;
    final nav = PlatformNav.height(context);
    final barHeight = barHeightOf(context);
    final half = (screen * .46).clamp(340.0, 440.0);
    final size = focus ? _Size.full : (tab == 0 ? _Size.half : _Size.bar);
    final height = switch (size) {
      _Size.bar => barHeight + nav,
      _Size.half => half + nav,
      _Size.full => screen,
    };
    final dark = Theme.of(context).brightness == Brightness.dark;

    Widget layer(_Size which, double h, Widget child) => Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: h,
      child: IgnorePointer(
        ignoring: size != which,
        child: ExcludeSemantics(
          excluding: size != which,
          child: AnimatedOpacity(
            opacity: size == which ? 1 : 0,
            duration: motion(
              context,
              size == which
                  ? Motion.sheetOut
                  : const Duration(milliseconds: 110),
            ),
            curve: Curves.easeOut,
            child: child,
          ),
        ),
      ),
    );

    return PopScope(
      canPop: !focus,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => focus = false);
      },
      child: AnnotatedRegion(
        value: overlayFor(dark || (focus && s.running)),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              Positioned.fill(
                bottom: (tab == 0 ? half : barHeight) + nav,
                child: ExcludeSemantics(
                  excluding: focus,
                  child: AnimatedSwitcher(
                    duration: motion(context, Motion.swap),
                    switchInCurve: Motion.ease,
                    child: KeyedSubtree(
                      key: ValueKey(tab),
                      child: const [_Today(), _Agenda(), _Inbox()][tab],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: motion(context, Motion.resize),
                  curve: Motion.ease,
                  height: height,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: tone.fill,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(size == _Size.full ? 0 : 26),
                    ),
                  ),
                  child: Stack(
                    children: [
                      layer(_Size.bar, barHeight, _Bar(onTap: grow)),
                      layer(_Size.half, half, _Half(onGo: grow)),
                      layer(
                        _Size.full,
                        screen,
                        BlockFocus(
                          onShrink: () => setState(() => focus = false),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          ignoring: focus,
                          child: ExcludeSemantics(
                            excluding: focus,
                            child: AnimatedOpacity(
                              duration: motion(context, Motion.release),
                              opacity: focus ? 0 : 1,
                              child: PlatformNav(
                                index: tab,
                                onSelect: (i) => setState(() => tab = i),
                                background: Colors.transparent,
                                selected: tone.ink,
                                unselected: tone.quiet,
                                indicator: tone.well,
                                badgeColor: c.slip,
                                onBadge: c.onSlip,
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
      ),
    );
  }
}

/// The block at its smallest: what you are doing, always one tap away.
class _Bar extends StatelessWidget {
  const _Bar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final tone = c.tone(s);
    return Padding(
      padding: const EdgeInsets.fromLTRB(blockEdge, 10, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Current step: ${s.nextStep}. Open focus.',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.running ? 'Now' : 'Paused',
                      style: blockType(
                        13.5,
                        weight: 540,
                        height: 1.2,
                        color: tone.quiet,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.nextStep,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: blockDisplay(19.5, weight: 680, color: tone.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          BlockSquare(
            label: 'Capture a thought',
            size: 52,
            color: c.slip,
            onTap: () => showBlockCapture(context),
            child: YMark(size: 26, color: c.onSlip),
          ),
          const SizedBox(width: 8),
          BlockSquare(
            label: 'Resume',
            size: 52,
            color: tone.button,
            onTap: onTap,
            child: Icon(PIcon.play(context), size: 28, color: tone.onButton),
          ),
        ],
      ),
    );
  }
}

class _Half extends StatelessWidget {
  const _Half({required this.onGo});
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final tone = c.tone(s);
    return Padding(
      padding: const EdgeInsets.fromLTRB(blockEdge, 22, blockEdge, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StepTicks(tone: tone),
          const SizedBox(height: 18),
          Text(
            s.taskTitle,
            style: blockType(17, weight: 580, color: tone.quiet),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              child: TextSwap(
                s.nextStep,
                style: blockDisplay(48, color: tone.ink),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: BlockButton(
                  label: s.running ? 'Keep going' : 'Resume',
                  icon: PIcon.play(context),
                  tone: tone,
                  onTap: onGo,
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
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _Top extends StatelessWidget {
  const _Top({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      blockEdge,
      MediaQuery.viewPaddingOf(context).top + 8,
      10,
      0,
    ),
    child: Row(
      children: [
        Expanded(child: child),
        IconButton(
          tooltip: 'Settings',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => blockPush(context, const BlockSettings()),
          icon: Icon(
            PIcon.settings(context),
            size: 24,
            color: BlockColors.of(context).ink,
          ),
        ),
      ],
    ),
  );
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow(this.item);
  final AgendaItem item;

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    return Semantics(
      checked: item.done,
      child: InkWell(
        onTap: () => s.update(() => item.done = !item.done),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(blockEdge, 13, blockEdge, 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: motion(context, Motion.release),
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(top: 1, right: 14),
                decoration: BoxDecoration(
                  color: item.done ? c.accent : null,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: item.done ? c.accent : c.quiet,
                    width: 2,
                  ),
                ),
                child: item.done
                    ? Icon(PIcon.check(context), size: 17, color: c.ground)
                    : null,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style:
                          blockType(
                            17.5,
                            weight: 540,
                            height: 1.35,
                            color: item.done ? c.quiet : c.ink,
                          ).copyWith(
                            decoration: item.done
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                    ),
                    if (item.detailLine != null)
                      Text(
                        item.detailLine!,
                        style: blockType(
                          14.5,
                          weight: item.important ? 600 : 440,
                          color: item.important ? c.ink : c.quiet,
                        ),
                      ),
                  ],
                ),
              ),
              if (item.when != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 1),
                  child: Text(
                    item.when!,
                    style: blockType(15.5, weight: 540, color: c.quiet),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Today extends StatelessWidget {
  const _Today();

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final later = s.agenda.where(
      (a) => a.section == AgendaSection.today && !a.active,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Top(child: Text(s.date, style: blockType(16.5, weight: 580))),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(top: 14, bottom: 8),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(blockEdge, 0, blockEdge, 4),
                child: Semantics(
                  header: true,
                  child: Text(
                    'Later today',
                    style: blockDisplay(26, weight: 680),
                  ),
                ),
              ),
              for (final item in later) _AgendaRow(item),
              Padding(
                padding: const EdgeInsets.fromLTRB(blockEdge, 0, blockEdge, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: BlockTextButton(
                    label: 'Too much right now?',
                    flush: true,
                    color: c.accent,
                    onTap: () => blockPush(context, const BlockOverwhelmed()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Agenda extends StatefulWidget {
  const _Agenda();

  @override
  State<_Agenda> createState() => _AgendaState();
}

class _AgendaState extends State<_Agenda> {
  final pages = PageController();
  int page = 0;

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    const titles = ['Today', 'Upcoming', 'Someday'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Top(child: Text('Agenda', style: blockType(16.5, weight: 580))),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: blockEdge - 8),
          child: Row(
            children: [
              for (final (i, t) in titles.indexed)
                Semantics(
                  selected: i == page,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => pages.animateToPage(
                      i,
                      duration:
                          motion(context, Motion.swap) +
                          const Duration(milliseconds: 1),
                      curve: Motion.ease,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 10, 12, 12),
                      child: AnimatedDefaultTextStyle(
                        duration: motion(context, Motion.swap),
                        style: blockDisplay(
                          34,
                          color: i == page
                              ? c.ink
                              : c.quiet.withValues(alpha: .8),
                        ),
                        child: Text(t),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: PageView(
            controller: pages,
            onPageChanged: (i) => setState(() => page = i),
            children: [
              for (final section in AgendaSection.values)
                ListView(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    for (final item in s.agenda.where(
                      (a) => a.section == section && !a.active,
                    ))
                      _AgendaRow(item),
                    if (section == AgendaSection.someday)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          blockEdge,
                          14,
                          blockEdge,
                          0,
                        ),
                        child: Text(
                          'No dates here, and no reminders.',
                          style: blockType(15.5, color: c.quiet),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Slips are handled one at a time, so the inbox never reads as a backlog.
class _Inbox extends StatelessWidget {
  const _Inbox();

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    final s = SampleScope.of(context);
    final item = s.captures.firstOrNull;
    final rest = s.captures.length - 1;

    void settle({bool toAgenda = false, bool toTask = false}) => s.update(() {
      s.captures.remove(item);
      if (toAgenda) s.agenda.add(AgendaItem(item!.text, AgendaSection.someday));
      if (toTask) s.steps.add(SampleStep(item!.text));
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Top(child: Text('Inbox', style: blockType(16.5, weight: 580))),
        Expanded(
          child: item == null
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(blockEdge, 20, 48, 0),
                  child: Text(
                    'Nothing waiting. Thoughts you capture land here.',
                    style: blockDisplay(34),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      blockEdge,
                      12,
                      blockEdge,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SlipStack(
                          item: item,
                          behind: rest.clamp(0, 2),
                          height: (box.maxHeight - 236).clamp(180.0, 300.0),
                        ),
                        const SizedBox(height: 18),
                        BlockButton(
                          label: 'Make it a task',
                          tone: Tone(
                            c.ground,
                            c.ink,
                            c.quiet,
                            c.accent,
                            c.ground,
                            c.rule,
                          ),
                          onTap: () => settle(toAgenda: true),
                        ),
                        const SizedBox(height: 4),
                        BlockTextButton(
                          label: 'Add it to ${s.taskTitle}',
                          color: c.ink,
                          onTap: () => settle(toTask: true),
                        ),
                        BlockTextButton(
                          label: 'Let it go',
                          color: c.quiet,
                          onTap: settle,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _SlipStack extends StatelessWidget {
  const _SlipStack({
    required this.item,
    required this.behind,
    required this.height,
  });
  final Capture item;
  final int behind;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = BlockColors.of(context);
    Widget slip(Color color, Widget? child) => Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: child,
    );
    return SizedBox(
      height: height + behind * 9,
      child: Stack(
        children: [
          for (var i = behind; i > 0; i--)
            Positioned(
              left: i * 9.0,
              right: i * 9.0,
              bottom: (behind - i) * 9.0,
              height: 60,
              child: slip(Color.lerp(c.slip, c.ground, i * .3)!, null),
            ),
          Positioned.fill(
            bottom: behind * 9.0,
            child: AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 320)),
              switchInCurve: Motion.ease,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, .06),
                    end: Offset.zero,
                  ).animate(a),
                  child: child,
                ),
              ),
              child: SizedBox.expand(
                key: ValueKey(item),
                child: slip(
                  c.slip,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Text(
                            item.text,
                            style: blockDisplay(
                              34,
                              weight: 640,
                              color: c.onSlip,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        behind == 0
                            ? item.when
                            : '${item.when}, ${SampleScope.of(context).captures.length - 1} more behind it',
                        style: blockType(15, weight: 500, color: c.onSlip),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
