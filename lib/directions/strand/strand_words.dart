import 'package:flutter/material.dart';

import '../../prototype/strings.dart';
import 'strand_style.dart';

/// Text that is changed where it is read. It looks like text, not like a form.
class StrandWords extends StatefulWidget {
  const StrandWords(
    this.text, {
    super.key,
    required this.label,
    this.hint = false,
    required this.style,
    this.starts = false,
    this.onChanged,
    this.onLeft,
  });
  final String text;

  /// What it is, for screen readers. With [hint] it also shows while empty.
  final String label;
  final bool hint;
  final TextStyle style;

  /// Asked for just now, so the keyboard comes to it.
  final bool starts;
  final ValueChanged<String>? onChanged;

  /// Nobody is writing any more.
  final ValueChanged<String>? onLeft;

  @override
  State<StrandWords> createState() => _StrandWordsState();
}

class _StrandWordsState extends State<StrandWords> {
  late final _field = TextEditingController(text: widget.text);
  late final _focus = FocusNode()..addListener(_moved);

  @override
  void initState() {
    super.initState();
    if (widget.starts) _focus.requestFocus();
  }

  void _moved() {
    if (_focus.hasFocus) return;
    final text = _field.text.trim();
    // A name cannot be left empty.
    if (text.isEmpty && !widget.hint && widget.onLeft == null) {
      _field.text = widget.text;
    }
    widget.onLeft?.call(text);
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.hint ? null : context.tr(widget.label),
    child: TextField(
      controller: _field,
      focusNode: _focus,
      maxLines: null,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (text) => widget.onChanged?.call(text.trim()),
      style: widget.style,
      decoration: InputDecoration(
        border: InputBorder.none,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        hintText: widget.hint ? context.tr(widget.label) : null,
        hintStyle: strandType(
          17,
          weight: 520,
          color: StrandColors.of(context).thread,
        ),
      ),
    ),
  );
}

/// A line for one more step. It stays open for the next one, and what is left
/// in it counts too.
class StrandAddStep extends StatefulWidget {
  const StrandAddStep({super.key, this.starts = false, required this.onAdd});

  /// Asked for just now, so the keyboard comes to it.
  final bool starts;
  final ValueChanged<String> onAdd;

  static const _size = 18.0;

  static TextStyle type(Color color) =>
      strandType(_size, weight: 500, height: 1.35, color: color);

  /// Where the loop of a step goes, beside its first line.
  static double middle(BuildContext context) =>
      12 + MediaQuery.textScalerOf(context).scale(_size) * .675;

  @override
  State<StrandAddStep> createState() => _StrandAddStepState();
}

class _StrandAddStepState extends State<StrandAddStep> {
  final _field = TextEditingController();
  late final FocusNode _focus = FocusNode()
    ..addListener(() {
      if (!_focus.hasFocus) _add();
    });

  @override
  void initState() {
    super.initState();
    if (widget.starts) _focus.requestFocus();
  }

  void _add() {
    final text = _field.text.trim();
    if (text.isEmpty || !mounted) return;
    _field.clear();
    widget.onAdd(text);
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = StrandColors.of(context);
    return TextField(
      controller: _field,
      focusNode: _focus,
      textInputAction: TextInputAction.next,
      textCapitalization: TextCapitalization.sentences,
      // Stays open for the next one.
      onEditingComplete: () =>
          _field.text.trim().isEmpty ? _focus.unfocus() : _add(),
      style: StrandAddStep.type(c.ink),
      decoration: InputDecoration(
        border: InputBorder.none,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        hintText: context.tr('Add a step'),
        hintStyle: strandType(17, weight: 520, color: c.thread),
      ),
    );
  }
}
