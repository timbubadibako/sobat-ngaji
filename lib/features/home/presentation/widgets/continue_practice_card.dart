import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/home_summary.dart';

/// Lets the user resume their last practice item in one tap.
class ContinuePracticeCard extends StatelessWidget {
  const ContinuePracticeCard({
    required this.item,
    required this.errorMessage,
    required this.onContinue,
    required this.onRetry,
    super.key,
  });

  final LatestPractice? item;
  final String? errorMessage;
  final VoidCallback onContinue;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeItem = item;

    if (errorMessage != null) {
      return AppCard(
        borderColor: AppColors.warning.withValues(alpha: 0.38),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_rounded, color: AppColors.warningText),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(errorMessage!)),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    if (activeItem == null) {
      return AppCard(
        onTap: onContinue,
        borderColor: AppColors.line,
        child: const Row(
          children: [
            Icon(Icons.history_rounded, color: AppColors.muted),
            SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Belum ada latihan selesai. Mulai latihan pertamamu.',
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.teal),
          ],
        ),
      );
    }

    final match = activeItem.matchScore;
    final cer = match == null ? null : (100 - match).clamp(0, 100);

    return AppCard(
      onTap: onContinue,
      borderColor: AppColors.aqua.withValues(alpha: 0.28),
      elevation: 2,
      shadowColor: AppColors.ink.withValues(alpha: 0.14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.aqua, AppColors.cyan],
              ),
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: const Icon(Icons.menu_book_rounded, color: AppColors.navy),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activeItem.surahName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(activeItem.ayahLabel, style: theme.textTheme.labelMedium),
                if (match != null && cer != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'CER $cer%       Kemiripan $match%',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.teal),
        ],
      ),
    );
  }
}
