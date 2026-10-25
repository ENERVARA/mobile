import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../state/health_profile_provider.dart';
import '../../../state/nutrition_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/page_header.dart';
import '../../widgets/skeleton.dart';
import 'exercise_log_tab.dart';
import 'food_log_tab.dart';
import 'overview_tab.dart';
import 'weekly_report_tab.dart';

const _tabs = <({String id, String label})>[
  (id: 'overview', label: 'Overview'),
  (id: 'food', label: 'Food Log'),
  (id: 'exercise', label: 'Exercise Log'),
  (id: 'report', label: 'Report'),
];

String _validTab(String? tab) => _tabs.any((t) => t.id == tab) ? tab! : 'overview';

/// Dietary Wellness — log food and exercise, track macros and review the week.
/// Ported from `DietaryWellnessPage.tsx`: the same four tabs, each a stack of
/// cards that reads top to bottom on a phone.
class DietaryWellnessPage extends ConsumerStatefulWidget {
  /// `?tab=` — `overview` (default), `food`, `exercise` or `report`.
  final String? initialTab;
  const DietaryWellnessPage({super.key, this.initialTab});

  @override
  ConsumerState<DietaryWellnessPage> createState() => _DietaryWellnessPageState();
}

class _DietaryWellnessPageState extends ConsumerState<DietaryWellnessPage> {
  late String _tab = _validTab(widget.initialTab);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ref.read(nutritionProvider).isLoaded) ref.read(nutritionProvider.notifier).load();
      if (!ref.read(healthProfileProvider).isLoaded) ref.read(healthProfileProvider.notifier).load();
    });
  }

  @override
  void didUpdateWidget(covariant DietaryWellnessPage old) {
    super.didUpdateWidget(old);
    // A deep link (`?tab=food`) arriving while the page is already open.
    if (old.initialTab != widget.initialTab) _tab = _validTab(widget.initialTab);
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(nutritionProvider.select((s) => s.isLoading && !s.isLoaded));

    return ShellPage(
      children: [
        const PageHeader(
          title: 'Dietary Wellness',
          subtitle: 'Log food and exercise, track your macros, and review your weekly progress.',
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          // The same filter chips as the Records page: fixed, wrapping, no sideways scroll.
          // One line on a phone: tighter chip padding, spread evenly across the width.
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final t in _tabs)
                RoundedChip(
                  label: t.label,
                  selected: _tab == t.id,
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  onTap: () => setState(() => _tab = t.id),
                ),
            ],
          ),
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: AppSpinner(size: 40)),
          )
        else
          switch (_tab) {
            'food' => const FoodLogTab(),
            'exercise' => const ExerciseLogTab(),
            'report' => const WeeklyReportTab(),
            _ => OverviewTab(onNavigate: (tab) => setState(() => _tab = tab)),
          },
      ],
    );
  }
}
