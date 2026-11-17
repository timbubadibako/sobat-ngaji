import 'package:flutter/material.dart';

import '../../domain/entities/weekly_insight.dart';

/// 3-Metrics Bento Row with distinct Neo-tinted surface colors.
class WeeklyReportCard extends StatelessWidget {
  const WeeklyReportCard({required this.insight, super.key});

  final WeeklyInsight insight;

  @override
  Widget build(BuildContext context) {
    final activeDaysCount = insight.activityDays.where((d) => d.ayahCount > 0).length;

    return Row(
      children: [
        _BentoMetricCell(
          value: '$activeDaysCount / 7',
          label: 'Hari Aktif',
          color: const Color(0xFF1A56FF),
          bgColor: const Color(0xFFEFF6FF),
          borderColor: const Color(0xFFDBEAFE),
        ),
        const SizedBox(width: 8),
        _BentoMetricCell(
          value: '${insight.averageScore}%',
          label: 'Rata-rata Skor',
          color: const Color(0xFF059669),
          bgColor: const Color(0xFFF0FDF4),
          borderColor: const Color(0xFFDCFCE7),
        ),
        const SizedBox(width: 8),
        _BentoMetricCell(
          value: '+${insight.growthPercent}%',
          label: 'Kenaikan',
          color: const Color(0xFFC2410C),
          bgColor: const Color(0xFFFFF7ED),
          borderColor: const Color(0xFFFFEDD5),
        ),
      ],
    );
  }
}

class _BentoMetricCell extends StatelessWidget {
  const _BentoMetricCell({
    required this.value,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.borderColor,
  });

  final String value;
  final String label;
  final Color color;
  final Color bgColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
