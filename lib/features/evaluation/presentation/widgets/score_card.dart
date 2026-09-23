import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/evaluation_result.dart';

/// Match score and confidence summary.
class ScoreCard extends StatelessWidget {
  const ScoreCard({required this.result, super.key});

  final EvaluationResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      borderColor: AppColors.line,
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.10),
      child: Row(
        children: [
          ScoreRing(score: result.matchScore),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Chip(
                  label: Text('AI Confidence · ${result.confidenceLevel}'),
                  backgroundColor: AppColors.aqua.withValues(alpha: 0.16),
                  side: const BorderSide(color: AppColors.aqua),
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text('Bacaan cukup stabil.', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xxs),
                Text(result.summary, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular score visualization.
class ScoreRing extends StatelessWidget {
  const ScoreRing({
    required this.score,
    this.dimension = 88,
    this.strokeWidth = 8,
    super.key,
  });

  final int score;
  final double dimension;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final safeScore = score.clamp(0, 100);
    return Semantics(
      label: 'Kecocokan $safeScore persen',
      child: SizedBox(
        width: dimension,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: dimension,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: safeScore / 100,
                    strokeWidth: strokeWidth,
                    backgroundColor: AppColors.surfaceMuted,
                    valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                  ),
                  Text(
                    '$safeScore',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text('Kecocokan', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
