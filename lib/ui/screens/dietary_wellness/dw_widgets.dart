import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/context_ext.dart';

/// The dashboard's *legacy* colour tokens (`--color-primary`, `--color-border`,
/// `--color-surface…`) — the Dietary Wellness page is built on the original
/// `Card` / `Button` / `Tabs` / `Input` primitives rather than the redesigned
/// ones, so it uses this palette, which flips with the theme.
class DwColors {
  final bool dark;
  const DwColors._(this.dark);
  factory DwColors.of(BuildContext context) => DwColors._(context.isDark);

  Color get primary => dark ? const Color(0xFF2EDBC9) : const Color(0xFF0BB5A6);
  Color get surface => dark ? const Color(0xFF141416) : Colors.white;
  Color get surfaceSecondary => dark ? const Color(0xFF1C1C1F) : const Color(0xFFF0F2F5);
  Color get border => dark ? const Color(0xFF2A2A2E) : const Color(0xFFE5E8EB);
  Color get text => dark ? const Color(0xFFF4F4F5) : const Color(0xFF111827);
  Color get textSecondary => dark ? const Color(0xFFA1A1AA) : const Color(0xFF6B7280);
  Color get textTertiary => dark ? const Color(0xFF63636B) : const Color(0xFF9CA3AF);
  Color get danger => const Color(0xFFEF4444);
}

/// `text-base font-semibold` card heading.
class DwHeading extends StatelessWidget {
  final String text;
  final double bottom;
  const DwHeading(this.text, {super.key, this.bottom = 12});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Text(
        text,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.5, color: DwColors.of(context).text),
      ),
    );
  }
}

/// `text-xs font-semibold uppercase` section label.
class DwUpperLabel extends StatelessWidget {
  final String text;
  final double bottom;
  const DwUpperLabel(this.text, {super.key, this.bottom = 8});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.5, color: DwColors.of(context).textTertiary),
      ),
    );
  }
}

enum DwButtonVariant { primary, secondary, ghost }

/// The legacy `Button` at size `sm` (`h-9 px-4 text-sm gap-1.5`, `rounded-[12px]`)
/// with optional leading/trailing icons.
class DwButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final DwButtonVariant variant;
  final bool isLoading;
  final IconData? leftIcon;
  final IconData? rightIcon;

  const DwButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = DwButtonVariant.primary,
    this.isLoading = false,
    this.leftIcon,
    this.rightIcon,
  });

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final Color? bg = variant == DwButtonVariant.primary ? c.primary : null;
    final Color fg = switch (variant) {
      DwButtonVariant.primary => Colors.white,
      DwButtonVariant.secondary => c.primary,
      DwButtonVariant.ghost => c.textSecondary,
    };
    final weight = variant == DwButtonVariant.ghost ? FontWeight.w500 : FontWeight.w600;
    final disabled = onPressed == null || isLoading;

    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : onPressed,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: variant == DwButtonVariant.secondary ? Border.all(color: c.primary, width: 1.5) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading) ...[
                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg)),
                const SizedBox(width: 6),
              ] else if (leftIcon != null) ...[
                Icon(leftIcon, size: 14, color: fg),
                const SizedBox(width: 6),
              ],
              Text(label, style: TextStyle(fontSize: 14, fontWeight: weight, height: 1.43, color: fg)),
              if (rightIcon != null) ...[
                const SizedBox(width: 6),
                Icon(rightIcon, size: 14, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// `text-xs font-semibold underline` link in the brand colour (or tertiary grey).
class DwTextLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool muted;
  final bool bold;
  const DwTextLink({super.key, required this.label, required this.onTap, this.muted = false, this.bold = true});

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final color = muted ? c.textTertiary : c.primary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          height: 1.33,
          color: color,
          decoration: TextDecoration.underline,
          decorationColor: color,
        ),
      ),
    );
  }
}

/// Round 38px remove control (`IconButton`) — `ph-x`.
class DwIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  const DwIconButton({super.key, required this.onTap, this.icon = PhosphorIconsRegular.x});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: 'Remove',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: t.soft, shape: BoxShape.circle),
          child: Icon(icon, size: 17.6, color: t.ink2),
        ),
      ),
    );
  }
}

/// The compact bordered number box used throughout the forms
/// (`h-9 rounded-[10px] border px-2 text-sm`).
class DwNumberInput extends StatefulWidget {
  final double? value;
  final ValueChanged<String> onChanged;
  /// Null = fill the available width (`w-full`).
  final double? width;
  final String? hint;
  final bool allowDecimal;

  const DwNumberInput({
    super.key,
    this.value,
    required this.onChanged,
    this.width,
    this.hint,
    this.allowDecimal = true,
  });

  @override
  State<DwNumberInput> createState() => _DwNumberInputState();
}

class _DwNumberInputState extends State<DwNumberInput> {
  late final TextEditingController _c = TextEditingController(text: _fmt(widget.value));

  static String _fmt(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.toInt().toString() : v.toString());

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return SizedBox(
      width: widget.width,
      height: 36,
      child: TextField(
        controller: _c,
        onChanged: widget.onChanged,
        keyboardType: TextInputType.numberWithOptions(decimal: widget.allowDecimal),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        style: TextStyle(fontSize: 14, color: c.text),
        cursorColor: c.primary,
        decoration: _boxDecoration(c, widget.hint),
      ),
    );
  }
}

InputDecoration _boxDecoration(DwColors c, String? hint) {
  OutlineInputBorder b() => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c.border),
      );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: c.surface,
    hintText: hint,
    hintStyle: TextStyle(fontSize: 14, color: c.textTertiary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
    border: b(),
    enabledBorder: b(),
    focusedBorder: b(),
  );
}

/// The compact text box (`h-9 rounded-[10px] border px-2 text-sm`).
class DwTextInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  const DwTextInput({super.key, required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return SizedBox(
      height: 36,
      child: TextField(
        controller: controller,
        style: TextStyle(fontSize: 14, color: c.text),
        cursorColor: c.primary,
        decoration: _boxDecoration(c, hint),
      ),
    );
  }
}

/// A label above a [DwNumberInput] (`text-xs` tertiary).
class DwLabeled extends StatelessWidget {
  final String label;
  final Widget child;
  const DwLabeled({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(fontSize: 12, height: 1.33, color: DwColors.of(context).textTertiary)),
        child,
      ],
    );
  }
}

/// The big search input (`Input` with a left icon: `h-12 rounded-[12px] border`,
/// `focus:ring-2` in the brand colour).
class DwSearchInput extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onChanged;
  const DwSearchInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
  });

  @override
  State<DwSearchInput> createState() => _DwSearchInputState();
}

class _DwSearchInputState extends State<DwSearchInput> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() => _focused = widget.focusNode.hasFocus);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 12, right: 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _focused ? c.primary : c.border),
        boxShadow: _focused ? [BoxShadow(color: c.primary.withValues(alpha: 0.2), spreadRadius: 2)] : const [],
      ),
      child: Row(
        children: [
          Icon(PhosphorIconsRegular.magnifyingGlass, size: 16, color: c.textTertiary),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              onChanged: widget.onChanged,
              style: TextStyle(fontSize: 16, color: c.text),
              cursorColor: c.primary,
              // The app theme gives every TextField a tinted fill and its own
              // border; switch all of it off so the box is plain white.
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: widget.hint,
                hintStyle: TextStyle(fontSize: 16, color: c.textTertiary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// `rounded-[14px] border p-3` panel.
class DwPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  const DwPanel({super.key, required this.child, this.margin = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

/// A logged-item row: `rounded-[10px] px-2 py-1.5` on the secondary surface, with
/// a title, a subtitle and a remove control.
class DwLogRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onRemove;
  const DwLogRow({super.key, required this.title, required this.subtitle, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(color: c.surfaceSecondary, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.43, color: c.text)),
                Text(subtitle, style: TextStyle(fontSize: 12, height: 1.33, color: c.textTertiary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          DwIconButton(onTap: onRemove),
        ],
      ),
    );
  }
}
