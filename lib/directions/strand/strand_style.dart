import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';

/// Colors, type and buttons. The thread itself is in strand_thread.dart.
class StrandColors {
  const StrandColors._({
    required this.ground,
    required this.raised,
    required this.ink,
    required this.quiet,
    required this.rule,
    required this.thread,
    required this.loose,
    required this.action,
    required this.onAction,
    required this.mark,
    required this.empty,
    required this.rim,
    required this.branch,
    required this.wash,
    required this.branchWash,
  });

  final Color ground, raised, ink, quiet, rule;
  final Color branch, wash, branchWash;

  /// The snail and the way it has walked. For drawing, not for text.
  final Color thread;

  /// The fill of the main button, and what is written on it.
  final Color action, onAction;

  /// What is chosen or can be pressed. In the dark theme it is not green, so
  /// the green there stays with the thread and the main button.
  final Color mark;

  /// The place of something not written yet, such as a step to add.
  final Color empty;

  /// The edge of a piece that floats. In the dark theme its tone is enough.
  final Color rim;

  /// Thread the snail has not reached, so it has no colour yet. For lines only,
  /// never for text.
  final Color loose;

  static const light = StrandColors._(
    ground: Color(0xFFF3F6F4),
    raised: Color(0xFFFFFFFF),
    ink: Color(0xFF15201B),
    quiet: Color(0xFF55635C),
    rule: Color(0xFFD5DDD8),
    thread: Color(0xFF1C6A4A),
    loose: Color(0xFF7F8783),
    action: Color(0xFF1C6A4A),
    onAction: Color(0xFFFFFFFF),
    mark: Color(0xFF1C6A4A),
    empty: Color(0xFF1C6A4A),
    rim: Color(0xFFD5DDD8),
    branch: Color(0xFF9A5312),
    wash: Color(0xFFDFEAE3),
    branchWash: Color(0xFFF2E2D1),
  );

  static const dark = StrandColors._(
    ground: Color(0xFF171918),
    raised: Color(0xFF222524),
    ink: Color(0xFFECEEED),
    quiet: Color(0xFFA6ACA9),
    rule: Color(0xFF363A38),
    thread: Color(0xFF2FA36F),
    loose: Color(0xFF7D8481),
    action: Color(0xFF1D7A50),
    onAction: Color(0xFFFFFFFF),
    mark: Color(0xFFDDE1DF),
    empty: Color(0xFFA6ACA9),
    rim: Color(0xFF222524),
    branch: Color(0xFFE2A465),
    wash: Color(0xFF303433),
    branchWash: Color(0xFF3C2F22),
  );

  static StrandColors of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? dark : light;
}

/// x position of the thread, and where content hangs off it.
const threadX = 34.0;
const hang = 64.0;
const edge = 20.0;

TextStyle strandType(
  double size, {
  double weight = 420,
  double? height,
  Color? color,
  double spacing = 0,
}) => TextStyle(
  fontFamily: 'AtkinsonNext',
  fontSize: size,
  height: height ?? 1.4,
  color: color,
  letterSpacing: spacing,
  fontVariations: [FontVariation('wght', weight)],
);

class StrandTheme extends StatelessWidget {
  const StrandTheme({super.key, required this.child});
  final Widget child;

  /// Made once for each theme of the app.
  static final _made = Expando<ThemeData>();

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final c = StrandColors.of(context);
    final dark = base.brightness == Brightness.dark;
    return Theme(
      data: _made[base] ??= base.copyWith(
        scaffoldBackgroundColor: c.ground,
        // The page of licenses is Material's own and lies on a card.
        cardColor: c.ground,
        appBarTheme: AppBarTheme(
          backgroundColor: c.ground,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: strandType(19, weight: 640, color: c.ink),
        ),
        // Material would tint plain text with a colour of its own.
        textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink),
        splashFactory: isIOS(context) ? NoSplash.splashFactory : null,
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: c.thread,
              brightness: base.brightness,
            ).copyWith(
              primary: c.action,
              onPrimary: c.onAction,
              surface: c.ground,
              onSurface: c.ink,
              outline: c.rule,
            ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: c.branch,
          selectionHandleColor: c.branch,
          selectionColor: c.branch.withValues(alpha: .25),
        ),
      ),
      child: AnnotatedRegion(
        value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
            ),
        child: DefaultTextStyle(
          style: strandType(17, color: c.ink),
          child: child,
        ),
      ),
    );
  }
}

/// Pushes a screen inside this direction, using the platform's transition.
Future<T?> strandPush<T>(BuildContext context, Widget screen) =>
    Navigator.of(context)
        .push(MaterialPageRoute<T>(builder: (_) => StrandTheme(child: screen)));

class StrandSwitch extends StatelessWidget {
  const StrandSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return Switch.adaptive(
      value: value,
      onChanged: onChanged,
      activeTrackColor: c.thread,
      inactiveThumbColor: isIOS(context) ? null : c.quiet,
      inactiveTrackColor: c.rule,
    );
  }
}

/// The one prominent action on a screen.
class StrandButton extends StatelessWidget {
  const StrandButton({
    super.key,
    required this.label,
    this.icon,
    this.radius = 18,
    required this.onTap,
  });
  final String label;
  final IconData? icon;
  final double radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return PressDip(
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: c.action,
          foregroundColor: c.onAction,
          minimumSize: const Size.fromHeight(60),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: strandType(19, weight: 640, height: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 24),
              const SizedBox(width: 10),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

/// Any other action. Its fill says that it can be pressed.
class StrandSmallButton extends StatelessWidget {
  const StrandSmallButton({
    super.key,
    required this.label,
    this.icon,
    required this.onTap,
  });
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  static const _size = 16.0, _pad = 8.0;

  /// The room it takes with one line of text, which is more than its fill.
  static double height(BuildContext context) => math.max(
    48,
    MediaQuery.textScalerOf(context).scale(_size) * 1.25 + _pad * 2,
  );

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    final style = TextButton.styleFrom(
      backgroundColor: c.wash,
      foregroundColor: c.mark,
      minimumSize: const Size(48, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: EdgeInsets.fromLTRB(icon == null ? 15 : 12, _pad, 15, _pad),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: strandType(_size, weight: 600, height: 1.25),
    );
    return icon == null
        ? TextButton(onPressed: onTap, style: style, child: Text(label))
        : TextButton.icon(
            onPressed: onTap,
            style: style,
            icon: Icon(icon, size: 19),
            label: Text(label),
          );
  }
}

/// Says that a row opens something. [line] is the height of the text it goes
/// with.
class StrandOpens extends StatelessWidget {
  const StrandOpens({super.key, required this.line});
  final double line;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.textScalerOf(context).scale(line),
    child: Icon(
      PIcon.forward(context),
      size: 20,
      color: StrandColors.of(context).quiet,
    ),
  );
}

class StrandIconButton extends StatelessWidget {
  const StrandIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final Widget icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    tooltip: label,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    iconSize: 24,
    color: StrandColors.of(context).ink,
    icon: icon,
  );
}
