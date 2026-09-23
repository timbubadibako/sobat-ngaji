import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/practice_item.dart';

/// Reference audio control kept close to the Arabic text.
class ReferenceAudioCard extends StatelessWidget {
  const ReferenceAudioCard({
    required this.item,
    required this.isLoading,
    required this.isPlaying,
    required this.onPlay,
    super.key,
  });

  final PracticeItem item;
  final bool isLoading;
  final bool isPlaying;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      child: Row(
        children: [
          FilledButton.tonalIcon(
            onPressed: isLoading || item.referenceAudioUrl.isEmpty
                ? null
                : onPlay,
            icon: isLoading
                ? const LoadingBars(color: AppColors.teal)
                : Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
            label: Text(
              item.referenceAudioUrl.isEmpty
                  ? 'Audio belum tersedia'
                  : isPlaying
                  ? 'Jeda referensi'
                  : 'Dengar referensi',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Referensi ${item.surahName} · ${item.ayahLabel}',
              style: theme.textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}
