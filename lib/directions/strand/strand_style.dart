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

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final c = StrandColors.of(context);
    final dark = base.brightness == Brightness.dark;
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: c.ground,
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

class StrandTextButton extends StatelessWidget {
  const StrandTextButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.align,
  });
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Alignment? align;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: color ?? StrandColors.of(context).ink,
      minimumSize: const Size(48, 48),
      alignment: align,
      padding: EdgeInsets.symmetric(horizontal: align == null ? 12 : 0),
      textStyle: strandType(16.5, weight: 560, height: 1.25),
    ),
    child: Text(label),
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
