import 'package:flutter/material.dart';

import 'platform.dart';
import 'strings.dart';

/// A plain stand-in for a home screen, used to judge widget designs in place.
/// The product will ship native Glance/RemoteViews and WidgetKit versions.
class WidgetStage extends StatelessWidget {
  const WidgetStage({
    super.key,
    required this.wallpaper,
    required this.tile,
    required this.caption,
    required this.wide,
    required this.small,
    required this.hidden,
  });

  final Color wallpaper, tile, caption;
  final Widget wide, small, hidden;

  @override
  Widget build(BuildContext context) {
    final ios = isIOS(context);
    final radius = BorderRadius.circular(ios ? 24 : 28);
    Widget framed(Widget child, double height) => SizedBox(
      height: height,
      child: ClipRRect(borderRadius: radius, child: child),
    );
    Widget tiles() => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: tile,
              borderRadius: BorderRadius.circular(ios ? 14 : 29),
            ),
          ),
      ],
    );
    return Scaffold(
      backgroundColor: wallpaper,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(child: tiles()),
                const SizedBox(height: 26),
                framed(wide, 168),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(child: framed(small, 168)),
                    const SizedBox(width: 18),
                    Expanded(child: framed(hidden, 168)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('Small'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: caption),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        context.tr('Step hidden'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: caption),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                ExcludeSemantics(child: tiles()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
