import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_agenda.dart';
import 'strand_arrive.dart';
import 'strand_dock.dart';
import 'strand_icons.dart';
import 'strand_inbox.dart';
import 'strand_settings.dart';
import 'strand_style.dart';
import 'strand_thread.dart';
import 'strand_today.dart';

class StrandShell extends StatefulWidget {
  const StrandShell({super.key, this.tab = 0});
  final int tab;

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
  ShellFlight? _flight;

  final _dock = GlobalKey();
  final _shells = ShellPlaces();
  final _scroll = [for (var i = 0; i < 3; i++) ScrollController()];

  late final _clock =
      AnimationController(vsync: this, duration: Motion.place, value: 1)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) setState(_settle);
        });

  void _settle() {
    _from = null;
    _flight = null;
  }

  void _go(int to) {
    if (to == tab) return _toTop();
    if (reduceMotion(context)) {
      _clock.value = 1;
      return setState(() {
        _settle();
        tab = to;
      });
    }
    setState(() {
      _flight = _fly(to);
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

  /// The shell only travels when both ends can be seen.
  ShellFlight? _fly(int to) {
    if (tab + to != 1) return null;
    final today = _shells.today?.call(), agenda = _shells.agenda?.call();
    if (today == null || agenda == null) return null;
    final top = MediaQuery.viewPaddingOf(context).top + 56;
    final bottom =
        MediaQuery.sizeOf(context).height - _dock.currentContext!.size!.height;
    for (final place in [today, agenda]) {
      if (place.at.dy < top || place.at.dy > bottom) return null;
    }
    return ShellFlight(
      today: today,
      agenda: agenda,
      // Turning back half way starts from there.
      from: _flight?.at(_clock.value) ?? 1.0 - tab,
      to: to == 0 ? 1 : 0,
    );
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
                  shells: _shells,
                  flies: _flight != null,
                  leaves: !here,
                  child: PrimaryScrollController(
                    controller: _scroll[i],
                    child: switch (i) {
                      0 => StrandToday(openAgenda: () => _go(1)),
                      1 => StrandAgenda(openToday: () => _go(0)),
                      _ => const StrandInbox(),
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
    final s = SampleScope.of(context);
    return PrimaryScrollController(
      controller: _scroll[tab],
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        bottomNavigationBar: StrandDock(key: _dock, index: tab, onSelect: _go),
        body: Stack(
          children: [
            Column(
              children: [
                StrandHeader(switch (tab) {
                  0 => s.date,
                  1 => 'Agenda',
                  _ => 'Inbox',
                }),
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
            if (_flight case final flight?)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: ShellFlightPainter(
                      StrandColors.of(context),
                      _clock,
                      flight,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class StrandHeader extends StatelessWidget {
  const StrandHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => OnThread(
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
              context.tr(title),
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
          onTap: () => strandPush(context, const StrandSettings()),
        ),
      ],
    ),
  );
}
