import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'strings.dart';

bool isIOS(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

/// Icons follow each platform's own set.
abstract final class PIcon {
  static IconData today(BuildContext c, {bool on = false}) => isIOS(c)
      ? (on
            ? CupertinoIcons.smallcircle_fill_circle_fill
            : CupertinoIcons.smallcircle_fill_circle)
      : (on ? Icons.adjust_rounded : Icons.adjust_rounded);
  static IconData agenda(BuildContext c, {bool on = false}) => isIOS(c)
      ? CupertinoIcons.calendar
      : (on ? Icons.calendar_today_rounded : Icons.calendar_today_outlined);
  static IconData inbox(BuildContext c, {bool on = false}) => isIOS(c)
      ? (on ? CupertinoIcons.tray_fill : CupertinoIcons.tray)
      : (on ? Icons.inbox_rounded : Icons.inbox_outlined);
  static IconData settings(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.gear : Icons.settings_outlined;
  static IconData play(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.play_fill : Icons.play_arrow_rounded;
  static IconData pause(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.pause_fill : Icons.pause_rounded;
  static IconData check(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.checkmark_alt : Icons.check_rounded;
  static IconData smaller(BuildContext c) => isIOS(c)
      ? CupertinoIcons.arrow_down_right_arrow_up_left
      : Icons.compress_rounded;
  static IconData forward(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.chevron_forward : Icons.arrow_forward_rounded;
  static IconData collapse(BuildContext c) => isIOS(c)
      ? CupertinoIcons.chevron_down
      : Icons.keyboard_arrow_down_rounded;
  static IconData language(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.globe : Icons.language_rounded;
  static IconData close(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.xmark : Icons.close_rounded;
}

class NavItem {
  const NavItem(this.label, this.icon, this.selectedIcon, {this.badge = 0});
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badge;
}

/// Material navigation bar on Android, tab bar on iOS.
class PlatformNav extends StatelessWidget {
  const PlatformNav({
    super.key,
    required this.index,
    required this.onSelect,
    required this.background,
    required this.selected,
    required this.unselected,
    required this.indicator,
    required this.badgeColor,
    required this.onBadge,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final Color background, selected, unselected, indicator, badgeColor, onBadge;

  static double height(BuildContext context) =>
      (isIOS(context) ? 52 : 68) + MediaQuery.viewPaddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final ios = isIOS(context);
    final count = _Inbox.countOf(context);
    final items = [
      NavItem(
        context.tr('Today'),
        PIcon.today(context),
        PIcon.today(context, on: true),
      ),
      NavItem(
        context.tr('Agenda'),
        PIcon.agenda(context),
        PIcon.agenda(context, on: true),
      ),
      NavItem(
        context.tr('Inbox'),
        PIcon.inbox(context),
        PIcon.inbox(context, on: true),
        badge: count,
      ),
    ];
    Widget icon(NavItem n, bool on) => Badge(
      isLabelVisible: n.badge > 0,
      backgroundColor: badgeColor,
      textColor: onBadge,
      label: Text('${n.badge}'),
      child: Icon(
        on ? n.selectedIcon : n.icon,
        size: ios ? 25 : 24,
        color: on ? selected : unselected,
      ),
    );
    if (ios) {
      return ColoredBox(
        color: background,
        child: SizedBox(
          height: height(context),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Row(
              children: [
                for (final (i, n) in items.indexed)
                  Expanded(
                    child: Semantics(
                      selected: i == index,
                      button: true,
                      label: n.label,
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            icon(n, i == index),
                            const SizedBox(height: 2),
                            Text(
                              n.label,
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontSize: 11,
                                fontVariations: const [
                                  FontVariation('wght', 550),
                                ],
                                color: i == index ? selected : unselected,
                              ),
                            ),
                          ],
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
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (s) => TextStyle(
              fontSize: 12,
              fontFamily: DefaultTextStyle.of(context).style.fontFamily,
              fontVariations: const [FontVariation('wght', 550)],
              color: s.contains(WidgetState.selected) ? selected : unselected,
            ),
          ),
        ),
        child: NavigationBar(
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          indicatorColor: indicator,
          selectedIndex: index,
          onDestinationSelected: onSelect,
          destinations: [
            for (final n in items)
              NavigationDestination(
                icon: icon(n, false),
                selectedIcon: icon(n, true),
                label: n.label,
              ),
          ],
        ),
      ),
    );
  }
}

/// Supplies the inbox count without tying the nav bar to a data source.
class InboxCount extends InheritedWidget {
  const InboxCount({super.key, required this.count, required super.child});
  final int count;
  @override
  bool updateShouldNotify(InboxCount old) => old.count != count;
}

abstract final class _Inbox {
  static int countOf(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<InboxCount>()?.count ?? 0;
}
