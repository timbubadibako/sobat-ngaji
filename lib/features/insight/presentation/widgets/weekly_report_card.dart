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
          icon: Icons.calendar_today_rounded,
          iconBg: const Color(0xFFEFF6FF),
        ),
        const SizedBox(width: 8),
        _BentoMetricCell(
          value: '${insight.averageScore}%',
          label: 'Rata-rata Skor',
          color: const Color(0xFF059669),
          icon: Icons.verified_rounded,
          iconBg: const Color(0xFFF0FDF4),
        ),
        const SizedBox(width: 8),
        _BentoMetricCell(
          value: '+${insight.growthPercent}%',
          label: 'Kenaikan',
          color: const Color(0xFFC2410C),
          icon: Icons.trending_up_rounded,
          iconBg: const Color(0xFFFFF7ED),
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
    required this.icon,
    required this.iconBg,
  });

  final String value;
  final String label;
  final Color color;
  final IconData icon;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: color,
                      letterSpacing: -0.3,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: color),
                ),
              ],
            ),
            const SizedBox(height: 4),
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
