import 'package:flutter/material.dart';

import '../../prototype/dates.dart';
import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_agenda.dart';
import 'strand_arrive.dart';
import 'strand_dock.dart';
import 'strand_flow.dart';
import 'strand_icons.dart';
import 'strand_reminders.dart';
import 'strand_settings.dart';
import 'strand_style.dart';
import 'strand_thread.dart';
import 'strand_today.dart';

/// A sheet to open at once, for a direct launch.
enum StrandOpen { none, capture, unstuck }

class StrandShell extends StatefulWidget {
  const StrandShell({super.key, this.tab = 0, this.open = StrandOpen.none});
  final int tab;
  final StrandOpen open;

  @override
  State<StrandShell> createState() => _StrandShellState();
}

class _StrandShellState extends State<StrandShell>
    with SingleTickerProviderStateMixin {
  late int tab = widget.tab;

  /// The place being left, until the next one has settled, and how much of it
  /// was there. Someone may leave before it has arrived.
  int? _from;
  double _there = 1;

  final _scroll = [for (var i = 0; i < 3; i++) ScrollController()];

  late final _clock =
      AnimationController(vsync: this, duration: Motion.place, value: 1)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) setState(_settle);
        });

  void _settle() => _from = null;

  @override
  void initState() {
    super.initState();
    if (widget.open == StrandOpen.none) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // The keyboard only opens once the window itself has focus.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      await (widget.open == StrandOpen.capture
          ? showStrandCapture(context)
          : showStrandUnstuck(context));
    });
  }

  void _go(int to) {
    if (to == tab) return _toTop();
    SampleScope.of(context).leave(reminders: tab == 2);
    if (reduceMotion(context)) {
      _clock.value = 1;
      return setState(() {
        _settle();
        tab = to;
      });
    }
    setState(() {
      _there = Arrive.words(_clock.value);
      _from = tab;
      tab = to;
    });
    _clock.forward(from: 0);
  }

  void _toTop() {
    final scroll = _scroll[tab];
    if (!scroll.hasClients) return;
    reduceMotion(context)
        ? scroll.jumpTo(0)
        : scroll.animateTo(0, duration: Motion.resize, curve: Motion.ease);
  }

  @override
  void dispose() {
    _clock.dispose();
    for (final scroll in _scroll) {
      scroll.dispose();
    }
    super.dispose();
  }

  /// All three stay alive, so each is found as it was left.
  Widget _place(int i) {
    final here = i == tab;
    return Positioned.fill(
      key: ValueKey(i),
      child: Offstage(
        offstage: !here && i != _from,
        child: TickerMode(
          enabled: here,
          child: ExcludeSemantics(
            excluding: !here,
            child: IgnorePointer(
              ignoring: !here,
              child: FadeTransition(
                opacity: here
                    ? kAlwaysCompleteAnimation
                    : _clock.drive(
                        Animatable.fromCallback(
                          (t) => _there * Arrive.leaving(t),
                        ),
                      ),
                child: Arrive(
                  clock: here ? _clock : kAlwaysCompleteAnimation,
                  child: PrimaryScrollController(
                    controller: _scroll[i],
                    child: switch (i) {
                      0 => StrandToday(here: here),
                      1 => StrandAgenda(openToday: () => _go(0)),
                      _ => StrandReminders(openToday: () => _go(0)),
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PrimaryScrollController(
      controller: _scroll[tab],
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        bottomNavigationBar: StrandDock(index: tab, onSelect: _go),
        body: Stack(
          children: [
            Column(
              children: [
                StrandHeader(
                  switch (tab) {
                    0 => context.date(today),
                    1 => context.tr('Agenda'),
                    _ => context.tr('Reminders'),
                  },
                  walked: tab == 0,
                  openToday: () => _go(0),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      for (var i = 0; i < 3; i++)
                        if (i != _from) _place(i),
                      // Leaves over the one that arrives, so the thread they
                      // share never fades.
                      if (_from case final i?) _place(i),
                    ],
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

class StrandHeader extends StatelessWidget {
  const StrandHeader(
    this.title, {
    super.key,
    required this.walked,
    required this.openToday,
  });
  final String title;
  final VoidCallback openToday;

  /// Whether the snail came this way.
  final bool walked;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return TweenAnimationBuilder(
      tween: ColorTween(end: walked ? c.thread : c.loose),
      duration: motion(context, Motion.swap),
      builder: (context, tone, _) => _build(context, tone),
    );
  }

  Widget _build(BuildContext context, Color? tone) => OnThread(
    tone: tone,
    from: MediaQuery.viewPaddingOf(context).top + 6,
    padding: EdgeInsets.fromLTRB(
      hang,
      MediaQuery.viewPaddingOf(context).top + 8,
      8,
      0,
    ),
    child: Row(
      children: [
        Expanded(
          child: Relay(
            child: Text(
              title,
              key: ValueKey(title),
              style: strandType(17, weight: 560),
            ),
          ),
        ),
        StrandIconButton(
          icon: StrandIcon(
            StrandGlyph.settings,
            color: StrandColors.of(context).ink,
          ),
          label: context.tr('Settings'),
          onTap: () => openStrandSettings(context, openToday: openToday),
        ),
      ],
    ),
  );
}
