import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

bool isIOS(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

/// Common actions keep each platform's own icons.
abstract final class PIcon {
  static IconData play(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.play_fill : Icons.play_arrow_rounded;
  static IconData pause(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.pause_fill : Icons.pause_rounded;
  static IconData check(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.checkmark_alt : Icons.check_rounded;
  static IconData forward(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.chevron_forward : Icons.chevron_right_rounded;
  static IconData add(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.add : Icons.add_rounded;
  static IconData calendar(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.calendar : Icons.calendar_today_outlined;
  static IconData collapse(BuildContext c) => isIOS(c)
      ? CupertinoIcons.chevron_down
      : Icons.keyboard_arrow_down_rounded;
  static IconData language(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.globe : Icons.language_rounded;
  static IconData close(BuildContext c) =>
      isIOS(c) ? CupertinoIcons.xmark : Icons.close_rounded;
}
