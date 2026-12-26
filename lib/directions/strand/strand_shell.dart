import 'package:flutter/material.dart';

import '../../prototype/motion.dart';
import '../../prototype/sample_state.dart';
import '../../prototype/strings.dart';
import 'strand_dock.dart';
import 'strand_icons.dart';
import 'strand_settings.dart';
import 'strand_style.dart';
import 'strand_today.dart';
import 'strand_today_snail.dart';

class StrandShell extends StatefulWidget {
  const StrandShell({super.key, this.tab = 0});
  final int tab;

  @override
  State<StrandShell> createState() => _StrandShellState();
}

class _StrandShellState extends State<StrandShell> {
  late int tab = widget.tab;
  final touch = SnailTouch();

  void _go(int to) => setState(() => tab = to);

  @override
  void dispose() {
    touch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: StrandDock(index: tab, onSelect: _go, touch: touch),
      body: AnimatedSwitcher(
        duration: motion(context, Motion.swap),
        switchInCurve: Motion.ease,
        child: KeyedSubtree(
          key: ValueKey(tab),
          child: switch (tab) {
            0 => StrandToday(openAgenda: () => _go(1), onSnail: touch.call),
            1 => _Agenda(openToday: () => _go(0)),
            _ => const _Inbox(),
          },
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

class _Agenda extends StatelessWidget {
  const _Agenda({required this.openToday});
  final VoidCallback openToday;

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
      final active = item == s.current && !item.done;
      final progress = active && item.steps.length > 1
          ? context.tr('Step {0} of {1}', [
              s.currentIndex + 1,
              item.steps.length,
            ])
          : null;
      final parts = [
        ?progress,
        for (final p in [item.when, item.detail])
          if (p != null) context.tr(p),
        if (item.important) context.tr('Important'),
      ];
      final meta = [
        for (final (i, p) in parts.indexed) i == 0 ? p : p.toLowerCase(),
      ].join(', ');
      final line = active || item.done ? Strand.done : strand;
      return Semantics(
        checked: item.done,
        child: InkWell(
          onTap: () => active
              ? openToday()
              : item == s.current
              ? s.toggle(item.steps.last)
              : s.update(() => item.done = !item.done),
          child: OnThread(
            above: line,
            below: line,
            knot: active || item.done ? Knot.done : Knot.ahead,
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
                        weight: active ? 640 : 480,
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
                      color: active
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
        const StrandHeader('Agenda'),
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
          if (toTask) s.addStep(item.text);
        });

    return Column(
      children: [
        const StrandHeader('Inbox'),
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
