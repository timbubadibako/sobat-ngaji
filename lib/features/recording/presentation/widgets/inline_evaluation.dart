import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../evaluation/domain/entities/evaluation_result.dart';
import '../../../evaluation/presentation/widgets/ayah_highlight_card.dart';
import '../../../evaluation/presentation/widgets/score_card.dart';

class InlineEvaluation extends StatelessWidget {
  const InlineEvaluation({required this.result, super.key});

  final EvaluationResult result;

  @override
  Widget build(BuildContext context) {
    HighlightSegment? issue;
    for (final segment in result.highlights) {
      if (segment.status == HighlightStatus.needsRetry ||
          segment.status == HighlightStatus.needsCheck) {
        issue = segment;
        break;
      }
    }
    LetterInsight? insight;
    for (final item in result.letterInsights) {
      if (item.mistakeCount > 0) {
        insight = item;
        break;
      }
    }

    return Column(
      children: [
        AppCard(
          borderColor: issue == null ? AppColors.success : AppColors.warning,
          elevation: AppElevation.level1,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScoreRing(
                score: result.matchScore,
                dimension: 64,
                strokeWidth: 7,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issue == null ? 'Bacaan terbaca baik' : 'Fokus perbaikan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(issue?.note.isNotEmpty == true ? issue!.note : result.summary),
                    if (insight != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Huruf ${insight.letter} perlu dilatih lebih tegas.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.warningText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: EdgeInsets.zero,
          borderColor: AppColors.line,
          child: ExpansionTile(
            key: const ValueKey('inline-evaluation-detail'),
            tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            childrenPadding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              0,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('Evaluation Card'),
            subtitle: const Text('Highlight huruf dan saran latihan'),
            children: [
              AyahHighlightCard(result: result),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  result.recommendation,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => context.push('/evaluation/${result.resultId}'),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Detail penuh'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
