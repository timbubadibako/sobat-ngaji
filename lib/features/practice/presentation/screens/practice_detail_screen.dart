import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../controllers/practice_controller.dart';
import '../controllers/reference_audio_controller.dart';
import '../../../recording/presentation/controllers/recording_controller.dart';
import '../../../local_asr/presentation/local_model_controller.dart';
import '../widgets/ayah_card.dart';
import '../widgets/reference_audio_card.dart';

/// Practice detail before the recording sprint begins.
class PracticeDetailScreen extends ConsumerStatefulWidget {
  const PracticeDetailScreen({required this.practiceId, super.key});

  final String practiceId;

  @override
  ConsumerState<PracticeDetailScreen> createState() =>
      _PracticeDetailScreenState();
}

class _PracticeDetailScreenState extends ConsumerState<PracticeDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      unawaited(ref.read(localModelControllerProvider.notifier).prepare());
      final controller = ref.read(recordingControllerProvider.notifier);
      await Future.wait([
        controller.prepare(widget.practiceId),
        controller.preflightMicrophone(),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final itemState = ref.watch(practiceItemProvider(widget.practiceId));
    final audioState = ref.watch(referenceAudioControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: SmoothContentTransition(
          child: itemState.when(
            loading: () => const LoadingState(message: 'Membuka latihan...'),
            error: (error, _) => ErrorStateView(error: error),
            data: (item) => ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.navClearance,
              ),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => context.go('/practice'),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(
                      child: Text(
                        item.surahName,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AyahCard(item: item),
                const SizedBox(height: AppSpacing.md),
                ReferenceAudioCard(
                  item: item,
                  isLoading: audioState.isLoading,
                  isPlaying:
                      audioState.valueOrNull?.isPlaying == true &&
                      audioState.valueOrNull?.activeUrl ==
                          item.referenceAudioUrl,
                  onPlay: () => ref
                      .read(referenceAudioControllerProvider.notifier)
                      .toggle(item.referenceAudioUrl),
                ),
                if (audioState.hasError) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Audio referensi belum dapat diputar. Coba lagi.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.errorText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                _PracticeFocusCard(
                  focus: item.focus,
                  estimatedMinutes: item.estimatedMinutes,
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () async {
                    await ref
                        .read(referenceAudioControllerProvider.notifier)
                        .stop();
                    if (context.mounted) {
                      context.go('/recording/${item.id}');
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Lanjut ke rekaman'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PracticeFocusCard extends StatelessWidget {
  const _PracticeFocusCard({
    required this.focus,
    required this.estimatedMinutes,
  });

  final String focus;
  final int estimatedMinutes;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderColor: AppColors.aqua.withValues(alpha: 0.42),
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.08),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: const Icon(
              Icons.hearing_rounded,
              color: AppColors.successText,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fokus latihan',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Dengarkan $focus pada audio referensi, lalu tirukan dengan tempo stabil.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      'Sekitar $estimatedMinutes menit',
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
