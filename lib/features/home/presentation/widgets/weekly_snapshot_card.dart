import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/home_summary.dart';

/// Weekly progress card with chart context and compact summary metrics.
class WeeklySnapshotCard extends StatelessWidget {
  const WeeklySnapshotCard({
    required this.snapshot,
    required this.trend,
    required this.errorMessage,
    super.key,
  });

  final WeeklySnapshot snapshot;
  final List<int> trend;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final bars = _weeklyBars(trend);
    final hasProgress =
        errorMessage == null &&
        bars.isNotEmpty &&
        trend.any((value) => value > 0);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!hasProgress)
            const _EmptyWeeklyBars()
          else
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final bar in bars)
                    Expanded(
                      child: _DayBar(day: bar.day, value: bar.value),
                    ),
                ],
              ),
            ),
          if (hasProgress) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                _Metric(label: 'sesi', value: '${snapshot.sessionsDone}'),
                const SizedBox(width: AppSpacing.xs),
                _Metric(label: 'target', value: '${snapshot.sessionsTarget}'),
                const SizedBox(width: AppSpacing.xs),
                _Metric(label: 'skor', value: '${snapshot.averageMatch}'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<_WeeklyBar> _weeklyBars(List<int> trend) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return List.generate(
      trend.length.clamp(0, days.length),
      (index) => _WeeklyBar(days[index], trend[index] / 100),
    );
  }
}

class _WeeklyBar {
  const _WeeklyBar(this.day, this.value);

  final String day;
  final double value;
}

class _DayBar extends StatelessWidget {
  const _DayBar({required this.day, required this.value, this.empty = false});

  final String day;
  final double value;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final clampedValue = value.clamp(0.04, 1.0);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(
          child: FractionallySizedBox(
            heightFactor: clampedValue,
            alignment: Alignment.bottomCenter,
            child: Container(
              width: 20,
              decoration: BoxDecoration(
                color: empty ? AppColors.line : null,
                gradient: empty
                    ? null
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF38BDF8), Color(0xFF1A56FF)],
                      ),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(day, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _EmptyWeeklyBars extends StatelessWidget {
  const _EmptyWeeklyBars();

  @override
  Widget build(BuildContext context) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return Semantics(
      label: 'Belum ada progres latihan minggu ini',
      child: SizedBox(
        height: 112,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final day in days)
              Expanded(child: _DayBar(day: day, value: 0.12, empty: true)),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: AppColors.teal,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}
