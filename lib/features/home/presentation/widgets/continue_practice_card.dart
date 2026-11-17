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

    return GestureDetector(
      onTap: onContinue,
      child: Container(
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
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: Color(0xFF1A56FF),
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activeItem.surahName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: const Color(0xFF0F172A),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    activeItem.ayahLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  if (match != null && cer != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Kemiripan $match%',
                            style: const TextStyle(
                              color: Color(0xFF059669),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'CER $cer%',
                            style: const TextStyle(
                              color: Color(0xFF2563EB),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF1A56FF),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
