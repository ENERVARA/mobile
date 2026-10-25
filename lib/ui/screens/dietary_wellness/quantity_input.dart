import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'dw_widgets.dart';

const _bucketTypes = {'bowl', 'cup', 'plate', 'handful'};
const _countTypes = {'count', 'piece', 'slice'};

/// Food-specific serving control: size buckets for bowl/cup/plate/handful foods,
/// a +/- stepper for countable foods, and a custom-grams override for any of
/// them — never assuming two different foods' "bowl" or "spoon" weigh the same.
/// Ported from `QuantityInput.tsx`.
class QuantityInput extends StatelessWidget {
  /// e.g. "bowl", "piece", "spoon" — drives whether the size picker or a raw
  /// number shows.
  final String quantityType;

  /// Current bucket label ("small"/"medium"/"large") or raw count/custom string.
  final String value;
  final ValueChanged<String> onChange;

  /// Exact grams, when the user has switched to a custom amount.
  final double? grams;
  final ValueChanged<double?> onGramsChange;

  const QuantityInput({
    super.key,
    required this.quantityType,
    required this.value,
    required this.onChange,
    required this.grams,
    required this.onGramsChange,
  });

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final isCustom = grams != null;

    if (_countTypes.contains(quantityType) && !isCustom) {
      final parsed = int.tryParse(value);
      final count = (parsed == null || parsed == 0) ? 1 : parsed;
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          _StepButton(icon: PhosphorIconsRegular.minus, onTap: () => onChange('${count > 1 ? count - 1 : 1}')),
          SizedBox(
            width: 40,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.text),
            ),
          ),
          _StepButton(icon: PhosphorIconsRegular.plus, onTap: () => onChange('${count + 1}')),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: DwTextLink(label: 'Enter grams instead', muted: true, bold: false, onTap: () => onGramsChange(100)),
          ),
        ],
      );
    }

    if (_bucketTypes.contains(quantityType) && !isCustom) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final size in const ['small', 'medium', 'large'])
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChange(size),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: value == size ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: value == size ? c.primary : c.border),
                ),
                child: Text(
                  size[0].toUpperCase() + size.substring(1),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.33,
                    color: value == size ? Colors.white : c.textSecondary,
                  ),
                ),
              ),
            ),
          DwTextLink(label: 'Enter grams instead', muted: true, bold: false, onTap: () => onGramsChange(150)),
        ],
      );
    }

    // spoon/glass: fixed-label buckets are handled upstream; still allow custom grams.
    if (!isCustom) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Text(value.isEmpty ? '1' : value, style: TextStyle(fontSize: 14, color: c.text)),
          DwTextLink(label: 'Enter grams instead', muted: true, bold: false, onTap: () => onGramsChange(10)),
        ],
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        DwNumberInput(
          width: 80,
          value: grams,
          // `Number(e.target.value) || 0`
          onChanged: (v) => onGramsChange(double.tryParse(v) ?? 0),
        ),
        Text('grams', style: TextStyle(fontSize: 14, color: c.textTertiary)),
        DwTextLink(label: 'Use standard sizes', muted: true, bold: false, onTap: () => onGramsChange(null)),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.border)),
        child: Icon(icon, size: 14, color: c.text),
      ),
    );
  }
}
