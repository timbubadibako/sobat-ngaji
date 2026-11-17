import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/interactive_quran_ayah.dart';
import '../../domain/entities/evaluation_result.dart';
import 'word_detail_sheet.dart';

/// Highlighted Arabic result with Kemenag-compliant RTL layout & semantic status legend.
class AyahHighlightCard extends StatelessWidget {
  const AyahHighlightCard({required this.result, super.key});

  final EvaluationResult result;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ayahNumber = _resolveAyahNumber(result.practiceId);

    final words = result.highlights.map((h) {
      return QuranWordItem(
        text: h.segment,
        status: switch (h.status) {
          HighlightStatus.read => QuranWordStatus.approved,
          HighlightStatus.current => QuranWordStatus.approved,
          HighlightStatus.needsCheck => QuranWordStatus.tajweedWarn,
          HighlightStatus.needsRetry => QuranWordStatus.makhrajError,
        },
        note: h.note,
        payload: h,
      );
    }).toList();

    return AppCard(
      borderColor: AppColors.line,
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Highlight ayat', style: Theme.of(context).textTheme.titleLarge),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  'Ayat $ayahNumber',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // LPMQ Kemenag Calligraphic Word-by-Word Renderer with Motion Fade-in
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
            duration: reduceMotion ? Duration.zero : AppMotion.normal,
            curve: Curves.easeOutCubic,
            builder: (context, opacity, child) {
              return Opacity(
                opacity: opacity,
                child: child,
              );
            },
            child: InteractiveQuranAyah(
              words: words,
              ayahNumber: ayahNumber,
              fontSize: 30.0,
              lineHeight: 2.2,
              onWordTap: (word) {
                if (word.payload is HighlightSegment) {
                  WordDetailSheet.show(context, word.payload as HighlightSegment);
                }
              },
            ),
          ),

          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(
                Icons.touch_app_outlined,
                size: 14,
                color: AppColors.muted,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(
                'Ketuk kata untuk melihat detail fonem & makhraj',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const HighlightLegend(),
        ],
      ),
    );
  }

  int _resolveAyahNumber(String practiceId) {
    final parts = practiceId.split('_');
    final last = parts.isNotEmpty ? int.tryParse(parts.last) : null;
    return last ?? 1;
  }
}

/// Semantic legend for highlight colors.
class HighlightLegend extends StatelessWidget {
  const HighlightLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: const [
        _LegendDot(color: AppColors.success, label: 'Terbaca baik'),
        _LegendDot(color: AppColors.info, label: 'Sedang dibaca'),
        _LegendDot(color: AppColors.warning, label: 'Perlu dicek'),
        _LegendDot(color: AppColors.error, label: 'Perlu diulang'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: AppSpacing.xxs),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}
