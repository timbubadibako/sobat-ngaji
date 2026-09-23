import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/home_summary.dart';

/// Strong Home hero that answers the next learning action.
class DailyQiraHero extends StatelessWidget {
  const DailyQiraHero({
    required this.dailyQira,
    required this.continuePractice,
    required this.onStart,
    super.key,
  });

  final DailyQira dailyQira;
  final ContinuePractice? continuePractice;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeItem = continuePractice;
    final hasContinue = activeItem != null;
    final score = activeItem?.lastMatch.clamp(0, 100);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.hero),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, AppColors.navy2],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.14),
            blurRadius: 42,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -22,
            right: 0,
            child: Text(
              'ض',
              style: TextStyle(
                color: AppColors.surfaceElevated.withValues(alpha: 0.08),
                fontSize: 132,
                height: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.aqua.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    hasContinue ? 'CONTINUE LEARNING' : 'DAILY QIRA',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.aqua,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                activeItem?.surahName ?? dailyQira.surahName,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: AppColors.surfaceElevated,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                activeItem?.ayahLabel ?? dailyQira.ayahLabel,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.surfaceElevated.withValues(alpha: 0.72),
                ),
              ),
              if (!hasContinue) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  dailyQira.arabicText,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontSize: 30,
                    height: 44 / 30,
                    color: AppColors.surfaceElevated,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (score != null) ...[
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: score / 100,
                    minHeight: 10,
                    backgroundColor: AppColors.surfaceElevated.withValues(
                      alpha: 0.14,
                    ),
                    valueColor: const AlwaysStoppedAnimation(AppColors.aqua),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(
                      'Skor latihan terakhir',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.surfaceElevated.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$score%',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.aqua,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hasContinue
                          ? 'Lanjutkan dari latihan terakhir dan rekam bacaanmu.'
                          : 'Belum ada latihan sebelumnya. Mulai dari Daily Qira hari ini.',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.surfaceElevated.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton.icon(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.aqua,
                      foregroundColor: AppColors.ink,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(hasContinue ? 'Lanjutkan' : 'Mulai'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
