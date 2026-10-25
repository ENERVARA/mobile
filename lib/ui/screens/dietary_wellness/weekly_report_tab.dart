import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/ui/app_messenger.dart';
import '../../../data/models/nutrition.dart';
import '../../../state/nutrition_provider.dart';
import '../../widgets/common.dart';
import 'dw_widgets.dart';
import 'report_charts.dart';

String _formatDay(String dateStr) {
  final d = DateTime.tryParse(dateStr);
  return d == null ? dateStr : DateFormat('EEE').format(d);
}

String _signed(double v) => '${v >= 0 ? '+' : ''}${fmtNum(v)}';

/// The week at a glance — calorie and protein charts, exercise, goal completion
/// and the change on last week, with the PDF export. Ported from
/// `WeeklyReportTab.tsx`.
class WeeklyReportTab extends ConsumerStatefulWidget {
  const WeeklyReportTab({super.key});

  @override
  ConsumerState<WeeklyReportTab> createState() => _WeeklyReportTabState();
}

class _WeeklyReportTabState extends ConsumerState<WeeklyReportTab> {
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(nutritionProvider).weeklyReport == null) _load();
    });
  }

  Future<void> _load([Future<void> Function()? action]) async {
    try {
      await (action ?? ref.read(nutritionProvider.notifier).loadWeeklyReport)();
    } catch (_) {
      /* surfaced by the API client */
    }
  }

  /// The PDF route is JWT-protected, so it is fetched through the API client and
  /// handed to the phone's own PDF viewer (the web triggers a file download).
  Future<void> _downloadPdf() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      final bytes = await ref.read(nutritionServiceProvider).fetchWeeklyReportBytes();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/enervara-weekly-report.pdf');
      await file.writeAsBytes(bytes);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) AppMessenger.error('No app available to open this file');
    } catch (_) {
      AppMessenger.error('Could not download the weekly report');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final s = ref.watch(nutritionProvider);
    final notifier = ref.read(nutritionProvider.notifier);
    final report = s.weeklyReport;

    if (s.weeklyReportLoading && report == null) {
      return Text('Loading weekly report…', style: TextStyle(fontSize: 16, color: c.textTertiary));
    }
    if (report == null) return const SizedBox.shrink();

    final calories = [for (final d in report.days) ChartPoint(_formatDay(d.date), d.hasLog ? d.caloriesIn : null)];
    final protein = [for (final d in report.days) ChartPoint(_formatDay(d.date), d.hasLog ? d.proteinG : null)];

    TextStyle line() => TextStyle(fontSize: 14, height: 1.43, color: c.text);

    Widget list(List<String> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 4), child: Text(items[i], style: line())),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 12,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  DwButton(
                    label: 'Prev',
                    variant: DwButtonVariant.ghost,
                    leftIcon: PhosphorIconsRegular.caretLeft,
                    onPressed: () => _load(notifier.goToPreviousWeek),
                  ),
                  Text(
                    '${report.weekStart} — ${report.weekEnd}',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.43, color: c.text),
                  ),
                  DwButton(
                    label: 'Next',
                    variant: DwButtonVariant.ghost,
                    rightIcon: PhosphorIconsRegular.caretRight,
                    onPressed: () => _load(notifier.goToNextWeek),
                  ),
                ],
              ),
              DwButton(
                label: 'Download PDF',
                variant: DwButtonVariant.secondary,
                leftIcon: PhosphorIconsRegular.downloadSimple,
                isLoading: _downloading,
                onPressed: _downloadPdf,
              ),
            ],
          ),
        ),
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Calories — daily intake'),
              DayBarChart(points: calories, color: c.primary, height: 220, seriesName: 'Calories', unit: 'kcal'),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Average ${fmtNum(report.avgDailyCalories)} kcal/day · '
                  '${fmtNum(report.oilyFoodDays)} day(s) with fried/oily foods',
                  style: TextStyle(fontSize: 12, height: 1.33, color: c.textTertiary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Protein trend'),
              DayLineChart(points: protein, color: c.primary, height: 180, seriesName: 'protein'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Exercise this week', bottom: 8),
              list([
                '${fmtNum(report.workoutFrequencyDays)} day(s) active',
                '${fmtNum(report.totalDurationMin)} min total',
                '${fmtNum(report.totalDistanceKm)} km covered',
                '${fmtNum(report.trainingVolumeKg)} kg training volume (reps x weight)',
              ]),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Goal completion', bottom: 8),
              list([
                'Calories: ${report.caloriesPct != null ? fmtNum(report.caloriesPct!) : '—'}%',
                'Protein: ${report.proteinPct != null ? fmtNum(report.proteinPct!) : '—'}%',
                'Fibre: ${report.fibrePct != null ? fmtNum(report.fibrePct!) : '—'}%',
                'Logging consistency: ${fmtNum(report.loggingConsistencyPct)}% of days logged',
              ]),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Vs. previous week', bottom: 8),
              list([
                'Calories in: ${_signed(report.caloriesInDelta)} kcal',
                'Calories burned: ${_signed(report.caloriesBurnedDelta)} kcal',
                'Protein: ${_signed(report.proteinDelta)} g',
              ]),
            ],
          ),
        ),
      ],
    );
  }
}
