import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_dock.dart';
import 'strand_flow.dart';
import 'strand_icons.dart';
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
    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: StrandDock(
        index: tab,
        onSelect: (i) => setState(() => tab = i),
      ),
      body: AnimatedSwitcher(
        duration: motion(context, Motion.swap),
        switchInCurve: Motion.ease,
        child: KeyedSubtree(
          key: ValueKey(tab),
          child: const [_Today(), _Agenda(), _Inbox()][tab],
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
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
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
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 12,
            ),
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
                      Expanded(
                        child: OnThread(
                          child: SizedBox(
                            height: MediaQuery.paddingOf(context).bottom + 12,
                          ),
                        ),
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
