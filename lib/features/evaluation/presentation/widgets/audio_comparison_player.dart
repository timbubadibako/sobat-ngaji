import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../practice/presentation/controllers/practice_controller.dart';
import '../../../practice/presentation/controllers/reference_audio_controller.dart';

/// Side-by-side audio player for Qari reference listening during evaluation.
class AudioComparisonPlayer extends ConsumerWidget {
  const AudioComparisonPlayer({required this.practiceId, super.key});

  final String practiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final itemState = ref.watch(practiceItemProvider(practiceId));
    final audioState = ref.watch(referenceAudioControllerProvider);

    return AppCard(
      borderColor: AppColors.line,
      child: itemState.when(
        loading: () => const SizedBox(
          height: 72,
          child: Center(child: LoadingBars(color: AppColors.teal)),
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (item) {
          final isPlaying = audioState.valueOrNull?.isPlaying == true &&
              audioState.valueOrNull?.activeUrl == item.referenceAudioUrl;
          final isLoading = audioState.isLoading;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.headphones_rounded,
                      size: 20,
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pembanding Audio Qari',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Syaikh Mahmud Khalil Al-Husary',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isPlaying)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LoadingBars(color: AppColors.teal),
                          const SizedBox(width: AppSpacing.xxs),
                          Text(
                            'Memutar',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Bandingkan pelafalan mad & makhraj rekamanmu dengan mendengarkan rujukan qari standar.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.ink.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: isLoading || item.referenceAudioUrl.isEmpty
                        ? null
                        : () => ref
                            .read(referenceAudioControllerProvider.notifier)
                            .toggle(item.referenceAudioUrl),
                    style: FilledButton.styleFrom(
                      backgroundColor: isPlaying ? AppColors.navy : AppColors.teal,
                      foregroundColor: AppColors.surfaceElevated,
                    ),
                    icon: isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: LoadingBars(color: AppColors.surfaceElevated),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 22,
                          ),
                    label: Text(
                      item.referenceAudioUrl.isEmpty
                          ? 'Audio Belum Tersedia'
                          : isPlaying
                          ? 'Jeda Referensi'
                          : 'Dengarkan Referensi',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '${item.surahName} · ${item.ayahLabel}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
