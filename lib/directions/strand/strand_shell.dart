import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_flow.dart';
import 'strand_settings.dart';
import 'strand_style.dart';

class StrandShell extends StatefulWidget {
  const StrandShell({super.key, this.tab = 0});
  final int tab;

  @override
  State<StrandShell> createState() => _StrandShellState();
}

class _StrandShellState extends State<StrandShell> {
  late int tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: motion(context, Motion.swap),
              switchInCurve: Motion.ease,
              child: KeyedSubtree(
                key: ValueKey(tab),
                child: const [_Today(), _Agenda(), _Inbox()][tab],
              ),
            ),
          ),
          if (tab != 0) const NowStrip(),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.ground,
              border: Border(top: BorderSide(color: c.rule)),
            ),
            child: PlatformNav(
              index: tab,
              onSelect: (i) => setState(() => tab = i),
              background: c.ground,
              selected: c.thread,
              unselected: c.quiet,
              indicator: c.wash,
              badgeColor: c.branch,
              onBadge: c.ground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the active step visible on every screen that is not about it.
class NowStrip extends StatelessWidget {
  const NowStrip({super.key, this.bottomInset = false});
  final bool bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    return Material(
      color: c.wash,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: bottomInset ? MediaQuery.viewPaddingOf(context).bottom : 0,
        ),
        child: OnThread(
          below: Strand.now,
          padding: const EdgeInsets.only(right: 12),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => strandPush(context, const StrandFocus()),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(hang, 12, 12, 12),
                    child: Semantics(
                      button: true,
                      label: context.tr('Current step: {0}. Open focus.', [
                        context.tr(s.nextStep),
                      ]),
                      excludeSemantics: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(s.running ? 'Now' : 'Paused'),
                            style: strandType(
                              14,
                              weight: 560,
                              height: 1.2,
                              color: c.thread,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr(s.nextStep),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: strandType(16.5, weight: 600, height: 1.25),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              StrandCaptureButton(
                size: 52,
                color: c.ground,
                onTap: () => showStrandCapture(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);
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
          child: Text(context.tr(title), style: strandType(17, weight: 560)),
        ),
        StrandIconButton(
          icon: PIcon.settings(context),
          label: context.tr('Settings'),
          onTap: () => strandPush(context, const StrandSettings()),
        ),
      ],
    ),
  );
}

class _Today extends StatelessWidget {
  const _Today();

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final i = s.currentIndex;
    return Column(
      children: [
        _Header(s.date),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const OnThread(child: SizedBox(height: 20)),
                      for (final step in s.steps.take(i))
                        OnThread(
                          knot: Knot.done,
                          knotY: 14,
                          padding: const EdgeInsets.fromLTRB(hang, 2, edge, 16),
                          child: Text(
                            context.tr(step.text),
                            style: strandType(17, color: c.quiet),
                          ),
                        ),
                      OnThread(
                        below: Strand.now,
                        padding: const EdgeInsets.fromLTRB(hang, 26, edge, 30),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(s.taskTitle),
                              style: strandType(
                                17,
                                weight: 600,
                                color: c.thread,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextSwap(
                              context.tr(s.nextStep),
                              style: strandType(
                                31,
                                weight: 640,
                                height: 1.2,
                                spacing: -.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final step in s.steps.skip(i + 1))
                        OnThread(
                          above: Strand.ahead,
                          below: Strand.ahead,
                          knot: Knot.ahead,
                          knotY: 22,
                          padding: const EdgeInsets.fromLTRB(
                            hang,
                            10,
                            edge,
                            10,
                          ),
                          child: Text(
                            context.tr(step.text),
                            style: strandType(17, color: c.quiet),
                          ),
                        ),
                      const Expanded(
                        child: OnThread(
                          below: Strand.ahead,
                          child: SizedBox(height: 24),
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
          padding: const EdgeInsets.fromLTRB(edge, 0, edge, 0),
          child: Row(
            children: [
              Expanded(
                child: StrandButton(
                  label: context.tr(s.running ? 'Keep going' : 'Resume'),
                  icon: PIcon.play(context),
                  onTap: () {
                    s.start();
                    strandPush(context, const StrandFocus());
                  },
                ),
              ),
              const SizedBox(width: 12),
              StrandCaptureButton(onTap: () => showStrandCapture(context)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: StrandTextButton(
            label: context.tr('Too much right now?'),
            color: c.quiet,
            onTap: () => strandPush(context, const StrandOverwhelmed()),
          ),
        ),
      ],
    );
  }
}

class _Agenda extends StatelessWidget {
  const _Agenda();

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);

    Widget heading(String text, Strand strand) => OnThread(
      above: strand,
      below: strand,
      padding: const EdgeInsets.fromLTRB(hang, 24, edge, 6),
      child: Semantics(
        header: true,
        child: Text(context.tr(text), style: strandType(22, weight: 640)),
      ),
    );

    Widget row(AgendaItem item, Strand strand) {
      final parts = [
        for (final p in [item.when, item.detail])
          if (p != null) context.tr(p),
        if (item.important) context.tr('Important'),
      ];
      final meta = [
        for (final (i, p) in parts.indexed) i == 0 ? p : p.toLowerCase(),
      ].join(', ');
      final line = item.active || item.done ? Strand.done : strand;
      return Semantics(
        checked: item.done,
        child: InkWell(
          onTap: () => item.active
              ? strandPush(context, const StrandFocus())
              : s.update(() => item.done = !item.done),
          child: OnThread(
            above: line,
            below: line,
            knot: item.active || item.done ? Knot.done : Knot.ahead,
            knotY: 24,
            padding: const EdgeInsets.fromLTRB(hang, 11, edge, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(item.title),
                  style:
                      strandType(
                        18,
                        weight: item.active ? 640 : 480,
                        height: 1.35,
                        color: item.done ? c.quiet : c.ink,
                      ).copyWith(
                        decoration: item.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    style: strandType(
                      15,
                      weight: item.important ? 600 : 420,
                      color: item.active
                          ? c.thread
                          : item.important
                          ? c.ink
                          : c.quiet,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    List<Widget> section(String title, AgendaSection which, Strand strand) => [
      heading(title, strand),
      for (final item in s.agenda.where((a) => a.section == which))
        row(item, strand),
    ];

    return Column(
      children: [
        const _Header('Agenda'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              ...section('Today', AgendaSection.today, Strand.done),
              ...section('Upcoming', AgendaSection.upcoming, Strand.ahead),
              // Someday is loose on purpose: no line ties it to a date.
              ...section('Someday', AgendaSection.someday, Strand.none),
            ],
          ),
        ),
      ],
    );
  }
}

class _Inbox extends StatefulWidget {
  const _Inbox();

  @override
  State<_Inbox> createState() => _InboxState();
}

class _InboxState extends State<_Inbox> {
  Capture? open;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final s = SampleScope.of(context);
    final selected = s.captures.contains(open) ? open : s.captures.firstOrNull;

    void settle(Capture item, {bool toAgenda = false, bool toTask = false}) =>
        s.update(() {
          s.captures.remove(item);
          if (toAgenda) {
            s.agenda.add(AgendaItem(item.text, AgendaSection.someday));
          }
          if (toTask) s.steps.add(SampleStep(item.text));
        });

    return Column(
      children: [
        const _Header('Inbox'),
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
                        padding: const EdgeInsets.fromLTRB(hang, 18, edge, 18),
                        child: Text(
                          context.tr(
                            s.captures.isEmpty
                                ? 'Nothing waiting. Thoughts you capture branch off here.'
                                : 'Thoughts you set aside. Sort them whenever you like.',
                          ),
                          style: strandType(17, color: c.quiet),
                        ),
                      ),
                      for (final item in s.captures)
                        OnThread(
                          knot: Knot.branch,
                          knotY: 26,
                          padding: const EdgeInsets.fromLTRB(
                            hang + 6,
                            0,
                            edge,
                            0,
                          ),
                          child: InkWell(
                            onTap: () => setState(() => open = item),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr(item.text),
                                    style: strandType(
                                      18,
                                      weight: 520,
                                      height: 1.35,
                                    ),
                                  ),
                                  Text(
                                    context.tr(item.when),
                                    style: strandType(15, color: c.quiet),
                                  ),
                                  AnimatedSize(
                                    duration: motion(context, Motion.swap),
                                    curve: Motion.ease,
                                    alignment: Alignment.topLeft,
                                    child: item != selected
                                        ? const SizedBox(width: double.infinity)
                                        : Wrap(
                                            spacing: 20,
                                            children: [
                                              StrandTextButton(
                                                label: context.tr(
                                                  'Make it a task',
                                                ),
                                                align: Alignment.centerLeft,
                                                color: c.thread,
                                                onTap: () => settle(
                                                  item,
                                                  toAgenda: true,
                                                ),
                                              ),
                                              StrandTextButton(
                                                label: context.tr(
                                                  'Add as a step',
                                                ),
                                                align: Alignment.centerLeft,
                                                color: c.thread,
                                                onTap: () =>
                                                    settle(item, toTask: true),
                                              ),
                                              StrandTextButton(
                                                label: context.tr('Let it go'),
                                                align: Alignment.centerLeft,
                                                color: c.quiet,
                                                onTap: () => settle(item),
                                              ),
                                            ],
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const Expanded(
                        child: OnThread(child: SizedBox(height: 96)),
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
