import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/weekly_insight.dart';

/// Actionable next-practice suggestion.
class SmartSuggestionCard extends StatelessWidget {
  const SmartSuggestionCard({required this.recommendation, super.key});

  final PracticeRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.navy,
      borderColor: AppColors.cyan.withValues(alpha: 0.28),
      elevation: AppElevation.level2,
      shadowColor: AppColors.navy.withValues(alpha: 0.22),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI menyarankan',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: AppColors.aqua),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Latih huruf',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.surfaceElevated,
                    ),
              ),
              if (recommendation.letter.isNotEmpty)
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Text(
                    recommendation.letter,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Text(
                '${recommendation.durationMinutes} menit',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.surfaceElevated,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            recommendation.instruction,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.surfaceElevated,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            onPressed: () => context.go('/practice'),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Latih rekomendasi'),
          ),
        ],
      ),
    );
  }
}
