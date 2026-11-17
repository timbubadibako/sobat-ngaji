import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../practice/presentation/controllers/practice_controller.dart';
import '../controllers/evaluation_controller.dart';
import '../widgets/ai_summary_card.dart';
import '../widgets/audio_comparison_player.dart';
import '../widgets/ayah_highlight_card.dart';
import '../widgets/research_metrics_card.dart';
import '../widgets/retry_next_actions.dart';
import '../widgets/score_card.dart';

/// AI evaluation result screen.
class EvaluationResultScreen extends ConsumerWidget {
  const EvaluationResultScreen({required this.resultId, super.key});

  final String resultId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultState = ref.watch(evaluationResultProvider(resultId));

    return AquaScreenScaffold(
      child: SmoothContentTransition(
        child: resultState.when(
          loading: () => const _EvaluationProcessing(),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(evaluationResultProvider(resultId)),
          ),
          data: (result) {
            final nextItemState = ref.watch(
              nextPracticeItemProvider(result.practiceId),
            );
            final nextItem = nextItemState.valueOrNull;
            final isResolvingNext = nextItemState.isLoading;

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.navClearance,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Evaluasi Bacaan',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          Text(
                            'Evaluasi awal dari sesi bacaan.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: const Text('Selesai'),
                      backgroundColor: AppColors.successSoft,
                      side: const BorderSide(color: AppColors.success),
                      labelStyle: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(
                            color: AppColors.successText,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ScoreCard(result: result),
                const SizedBox(height: AppSpacing.md),
                AyahHighlightCard(result: result),
                const SizedBox(height: AppSpacing.md),
                AudioComparisonPlayer(practiceId: result.practiceId),
                const SizedBox(height: AppSpacing.md),
                AiSummaryCard(result: result),
                const SizedBox(height: AppSpacing.md),
                ResearchMetricsCard(result: result),
                const SizedBox(height: AppSpacing.md),
                RetryNextActions(
                  onRetry: () => context.go('/recording/${result.practiceId}'),
                  onNext: isResolvingNext
                      ? null
                      : () => context.go(
                          nextItem == null
                              ? '/insight'
                              : '/practice/${nextItem.id}',
                        ),
                  nextLabel: isResolvingNext
                      ? 'Menyiapkan ayat'
                      : nextItem == null
                      ? 'Lihat Insight'
                      : 'Ayat berikutnya',
                  nextIcon: nextItem == null
                      ? Icons.insights_rounded
                      : Icons.arrow_forward_rounded,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EvaluationProcessing extends StatelessWidget {
  const _EvaluationProcessing();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: AppCard(
          color: AppColors.navy,
          borderColor: AppColors.cyan.withValues(alpha: 0.32),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LoadingBars(color: AppColors.aqua, width: 72, height: 36),
              const SizedBox(height: AppSpacing.md),
              Text(
                'AI memproses bacaan',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.surfaceElevated,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Menyiapkan skor dan bagian yang perlu diperbaiki.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.surfaceElevated.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
