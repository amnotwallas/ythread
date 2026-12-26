import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
  static IconData check(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.checkmark_alt : Icons.check_rounded;
  static IconData forward(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.chevron_forward : Icons.arrow_forward_rounded;
  static IconData collapse(BuildContext c) => isIOS(c)
      ? CupertinoIcons.chevron_down
      : Icons.keyboard_arrow_down_rounded;
  static IconData language(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.globe : Icons.language_rounded;
  static IconData add(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.add : Icons.add_rounded;
  static IconData close(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.xmark : Icons.close_rounded;
}
