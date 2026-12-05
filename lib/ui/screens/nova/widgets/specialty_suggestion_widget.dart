import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/context_ext.dart';
import '../../../../data/constants/specialities.dart';
import '../../../../data/models/chat.dart';

/// "A [speciality] expert may be better suited to help" — the cross-speciality
/// suggestion shown above the composer. Ported from `SpecialtySuggestionWidget.tsx`.
class SpecialtySuggestionWidget extends StatelessWidget {
  final SpecialtySuggestion suggestion;
  final VoidCallback onSwitch;
  final VoidCallback onDismiss;
  final bool loading;

  const SpecialtySuggestionWidget({
    super.key,
    required this.suggestion,
    required this.onSwitch,
    required this.onDismiss,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = specialityName(suggestion.slug);

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.25)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.teal.withValues(alpha: 0.08),
            const Color(0xFF1165F2).withValues(alpha: 0.05),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Icon(PhosphorIconsFill.lightbulb, size: 16, color: AppColors.teal),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (suggestion.displayMessage.isNotEmpty)
                      Text(
                        suggestion.displayMessage,
                        style: TextStyle(fontSize: 13.6, height: 1.625, color: t.ink),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text.rich(
                        TextSpan(
                          text: 'A ',
                          children: [
                            TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const TextSpan(text: ' expert may be better suited to help.'),
                          ],
                        ),
                        style: TextStyle(fontSize: 12.48, height: 1.5, color: t.ink3),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Action(
                  label: loading ? 'Switching...' : 'Switch to $name',
                  background: AppColors.teal,
                  foreground: Colors.white,
                  enabled: !loading,
                  onTap: onSwitch,
                ),
              ),
              const SizedBox(width: 8),
              _Action(
                label: 'Continue here',
                background: t.soft,
                foreground: t.ink2,
                enabled: !loading,
                onTap: onDismiss,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final bool enabled;
  final VoidCallback onTap;
  const _Action({
    required this.label,
    required this.background,
    required this.foreground,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.8, fontWeight: FontWeight.w600, height: 1.5, color: foreground),
          ),
        ),
      ),
    );
  }
}
