import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/weekly_insight.dart';

/// Simple weekly trend bars with meaningful score progression.
class WeeklyTrendChart extends StatelessWidget {
  const WeeklyTrendChart({required this.values, super.key});

  final List<TrendDay> values;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderColor: AppColors.line,
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tren skor', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 148,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 20,
                            child: Text(
                              day.sessionCount == 0 ? '-' : '${day.score}',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: day.sessionCount == 0
                                    ? AppColors.muted
                                    : AppColors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final factor = day.sessionCount == 0
                                    ? 0.04
                                    : (day.score / 100).clamp(0.08, 1.0);
                                return Align(
                                  alignment: Alignment.bottomCenter,
                                  child: SizedBox(
                                    width: 18,
                                    height: constraints.maxHeight * factor,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: day.sessionCount == 0
                                            ? AppColors.line
                                            : AppColors.teal,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.small,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _weekday(day.date),
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _weekday(DateTime date) =>
      const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][date.weekday - 1];
}
