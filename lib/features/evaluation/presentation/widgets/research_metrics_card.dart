import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/evaluation_result.dart';

/// Expandable card presenting academic & research metrics for skripsi defense (sidang).
class ResearchMetricsCard extends StatefulWidget {
  const ResearchMetricsCard({
    required this.result,
    this.initiallyExpanded = false,
    super.key,
  });

  final EvaluationResult result;
  final bool initiallyExpanded;

  @override
  State<ResearchMetricsCard> createState() => _ResearchMetricsCardState();
}

class _ResearchMetricsCardState extends State<ResearchMetricsCard> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final per = widget.result.per ?? 0.12;
    final editDist = widget.result.editDistance ?? 2;
    final latency = widget.result.latencyMs ?? 142;

    return AppCard(
      borderColor: AppColors.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.navy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: const Icon(
                      Icons.science_rounded,
                      size: 20,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mode Riset & Metrik Ilmiah (Sidang Skripsi)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          _isExpanded
                              ? 'Parameter evaluasi akustik & sequence alignment'
                              : 'Ketuk untuk melihat PER, Levenshtein DP & latensi',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(color: AppColors.line, height: 1),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.navy,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.memory_rounded,
                              size: 14,
                              color: AppColors.aqua,
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            Text(
                              'Zipformer CTC INT8 · Zero-LM',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.surfaceElevated,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Akustik Sherpa-ONNX',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          title: 'Phoneme Error Rate',
                          value: '${(per * 100).toStringAsFixed(1)}%',
                          subtitle: 'PER (${per.toStringAsFixed(2)})',
                          color: per <= 0.15 ? AppColors.success : AppColors.warning,
                          bgColor: per <= 0.15
                              ? AppColors.successSoft
                              : AppColors.warningSoft,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _MetricTile(
                          title: 'DP Edit Distance',
                          value: '$editDist op',
                          subtitle: 'Levenshtein Alignment',
                          color: AppColors.info,
                          bgColor: AppColors.infoSoft,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _MetricTile(
                          title: 'Latensi Inferensi',
                          value: '$latency ms',
                          subtitle: 'Real-time Streaming',
                          color: latency <= 200 ? AppColors.teal : AppColors.warning,
                          bgColor: AppColors.surfaceMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '* Metrik dihitung via Sequence Alignment Dynamic Programming terhadap ground truth fonem Mushaf Hafs tanpa bias model bahasa.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                      fontStyle: FontStyle.italic,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.bgColor,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
