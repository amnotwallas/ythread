import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../prototype/motion.dart';
import '../../prototype/platform.dart';
import '../../prototype/sample_state.dart';

/// Direction B. The active task is one solid object docked at the bottom of
/// every screen. Its size says how much attention it gets, its colour says
/// whether it is running (deep) or paused (pale). Thoughts are paper slips.
class BlockColors {
  const BlockColors._({
    required this.ground,
    required this.ink,
    required this.quiet,
    required this.rule,
    required this.running,
    required this.paused,
    required this.slip,
    required this.onSlip,
    required this.accent,
  });

  final Color ground, ink, quiet, rule, slip, onSlip, accent;
  final Tone running, paused;

  static const light = BlockColors._(
    ground: Color(0xFFFBFCFB),
    ink: Color(0xFF111A15),
    quiet: Color(0xFF55625B),
    rule: Color(0xFFDCE3DE),
    running: Tone(
      Color(0xFF123D2E),
      Color(0xFFF1F7F1),
      Color(0xFFA9C9B6),
      Color(0xFFCFE8D5),
      Color(0xFF0D2A1F),
      Color(0xFF1F5140),
    ),
    paused: Tone(
      Color(0xFFC3DFCC),
      Color(0xFF0F2A1E),
      Color(0xFF2F5442),
      Color(0xFF123D2E),
      Color(0xFFFFFFFF),
      Color(0xFFACCFB8),
    ),
    slip: Color(0xFFF2E6AE),
    onSlip: Color(0xFF2A2408),
    accent: Color(0xFF123D2E),
  );

  static const dark = BlockColors._(
    ground: Color(0xFF0B0F0D),
    ink: Color(0xFFE9EFEB),
    quiet: Color(0xFF9BA8A0),
    rule: Color(0xFF27302B),
    running: Tone(
      Color(0xFF1E6547),
      Color(0xFFF4FAF6),
      Color(0xFFC0DFCD),
      Color(0xFFD5EEDD),
      Color(0xFF0A2318),
      Color(0xFF2D7A59),
    ),
    paused: Tone(
      Color(0xFF1B2F26),
      Color(0xFFE0EDE5),
      Color(0xFFA3BDAE),
      Color(0xFF93D6B1),
      Color(0xFF08160F),
      Color(0xFF294438),
    ),
    slip: Color(0xFFD6C98F),
    onSlip: Color(0xFF221D07),
    accent: Color(0xFF93D6B1),
  );

  static BlockColors of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? dark : light;

  Tone tone(SampleState s) => s.running ? running : paused;
}

/// Colours that belong together on one block.
class Tone {
  const Tone(
    this.fill,
    this.ink,
    this.quiet,
    this.button,
    this.onButton,
    this.well,
  );
  final Color fill, ink, quiet, button, onButton, well;
}

const blockEdge = 22.0;

TextStyle blockType(
  double size, {
  double weight = 440,
  double? height,
  Color? color,
}) => TextStyle(
  fontFamily: 'MonaSans',
  fontSize: size,
  height: height ?? 1.4,
  color: color,
  fontVariations: [
    FontVariation('wght', weight),
    const FontVariation('wdth', 100),
  ],
);

/// Condensed display style: long next steps stay large without extra lines.
TextStyle blockDisplay(double size, {double weight = 720, Color? color}) =>
    TextStyle(
      fontFamily: 'MonaSans',
      fontSize: size,
      height: 1.06,
      color: color,
      letterSpacing: -.2,
      fontVariations: [
        FontVariation('wght', weight),
        const FontVariation('wdth', 76),
      ],
    );

class BlockTheme extends StatelessWidget {
  const BlockTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final c = BlockColors.of(context);
    final dark = base.brightness == Brightness.dark;
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: c.ground,
        splashFactory: isIOS(context) ? NoSplash.splashFactory : null,
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: c.running.fill,
              brightness: base.brightness,
            ).copyWith(
              primary: c.accent,
              surface: c.ground,
              onSurface: c.ink,
              outline: c.rule,
            ),
      ),
      child: AnnotatedRegion(
        value: overlayFor(dark),
        child: DefaultTextStyle(
          style: blockType(16.5, color: c.ink),
          child: child,
        ),
      ),
    );
  }
}

SystemUiOverlayStyle overlayFor(bool lightIcons) =>
    (lightIcons ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
        );

Future<void> blockPush(BuildContext context, Widget screen) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => BlockTheme(child: screen)));

class BlockButton extends StatelessWidget {
  const BlockButton({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    required this.onTap,
  });
  final String label;
  final Tone tone;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressDip(
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: tone.button,
        foregroundColor: tone.onButton,
        minimumSize: const Size.fromHeight(66),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: blockType(19.5, weight: 680, height: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 26), const SizedBox(width: 8)],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    ),
  );
}

/// Secondary square action that sits in a well of the block.
class BlockSquare extends StatelessWidget {
  const BlockSquare({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
    required this.child,
    this.size = 66,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: PressDip(
      scale: .95,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
}

class BlockTextButton extends StatelessWidget {
  const BlockTextButton({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
    this.flush = false,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool flush;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: color,
      minimumSize: const Size(48, 48),
      alignment: flush ? Alignment.centerLeft : null,
      padding: EdgeInsets.symmetric(horizontal: flush ? 0 : 12),
      textStyle: blockType(16, weight: 580, height: 1.25),
    ),
    child: Text(label),
  );
}

/// One segment per step: filled is done, ringed-in is current.
class StepTicks extends StatelessWidget {
  const StepTicks({super.key, required this.tone});
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final s = SampleScope.of(context);
    return Semantics(
      label: 'Step ${s.currentIndex + 1} of ${s.steps.length}',
      child: Row(
        children: [
          for (final (i, step) in s.steps.indexed) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: AnimatedContainer(
                duration: motion(context, Motion.swap),
                height: 7,
                decoration: BoxDecoration(
                  color: step.done
                      ? tone.ink
                      : i == s.currentIndex
                      ? Color.lerp(tone.fill, tone.ink, .5)
                      : tone.well,
                  borderRadius: BorderRadius.circular(3.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
