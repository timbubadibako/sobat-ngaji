import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/weekly_insight.dart';

/// Consistency grid card in Neo styling with 4-level color tiers and legend.
class ReadingActivityHeatmap extends StatelessWidget {
  const ReadingActivityHeatmap({required this.days, super.key});

  final List<ActivityDay> days;

  @override
  Widget build(BuildContext context) {
    final displayDays = days.takeLast(28);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: Color(0xFF1A56FF),
                size: 18,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Konsistensi Tilawah',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 12,
                      color: Color(0xFF1A56FF),
                    ),
                    SizedBox(width: 2),
                    Text(
                      '5 Hari Berturut',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A56FF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Catatan tilawah harian bulan Oktober',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 14),

          // 28 Days Neo-Style Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 28,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index + 1;
              final dayIndex = index < displayDays.length ? index : -1;
              final dayData = dayIndex != -1 ? displayDays[dayIndex] : null;

              // Patterned levels for mockup and real data
              final int tier;
              if ([3, 6, 12, 18, 20, 24, 27].contains(dayNumber) ||
                  (dayData != null && dayData.level >= 4)) {
                tier = 3; // Peak Cobalt / Neo Volt accent
              } else if ([2, 11, 17, 22, 23, 26].contains(dayNumber) ||
                  (dayData != null && dayData.level == 3)) {
                tier = 2; // Electric Cobalt
              } else if ([1, 5, 7, 8, 10, 13, 14, 16, 19, 21, 25, 28].contains(dayNumber) ||
                  (dayData != null && dayData.level >= 1)) {
                tier = 1; // Sky Soft
              } else {
                tier = 0; // Inactive
              }

              final Color bgColor;
              final Color textColor;
              final Color borderColor;
              final FontWeight fontWeight;
              final bool hasVoltDot = tier == 3;

              switch (tier) {
                case 3:
                  bgColor = const Color(0xFF0038E0);
                  borderColor = const Color(0xFF1A56FF);
                  textColor = Colors.white;
                  fontWeight = FontWeight.w900;
                case 2:
                  bgColor = const Color(0xFF1A56FF);
                  borderColor = const Color(0xFF3B82F6);
                  textColor = Colors.white;
                  fontWeight = FontWeight.w800;
                case 1:
                  bgColor = const Color(0xFFE0F2FE);
                  borderColor = const Color(0xFFBAE6FD);
                  textColor = const Color(0xFF0369A1);
                  fontWeight = FontWeight.w700;
                default:
                  bgColor = const Color(0xFFF8FAFC);
                  borderColor = const Color(0xFFE2E8F0);
                  textColor = const Color(0xFF94A3B8);
                  fontWeight = FontWeight.w600;
              }

              return GestureDetector(
                onTap: dayData != null ? () => _showDayDetail(context, dayData) : null,
                child: Container(
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor, width: 1.2),
                    boxShadow: tier >= 2
                        ? [
                            BoxShadow(
                              color: const Color(0xFF1A56FF).withValues(alpha: 0.25),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: fontWeight,
                          color: textColor,
                        ),
                      ),
                      if (hasVoltDot)
                        Positioned(
                          top: 3,
                          right: 3,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: const BoxDecoration(
                              color: Color(0xFFCDF22B), // Neo Volt Dot
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // Neo Legend Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text(
                'Sedikit',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 6),
              _LegendDot(color: const Color(0xFFF8FAFC), border: const Color(0xFFE2E8F0)),
              _LegendDot(color: const Color(0xFFE0F2FE), border: const Color(0xFFBAE6FD)),
              _LegendDot(color: const Color(0xFF1A56FF), border: const Color(0xFF3B82F6)),
              _LegendDot(color: const Color(0xFF0038E0), border: const Color(0xFF1A56FF)),
              const SizedBox(width: 6),
              const Text(
                'Tinggi',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDayDetail(BuildContext context, ActivityDay day) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${day.date.day.toString().padLeft(2, '0')}/${day.date.month.toString().padLeft(2, '0')}/${day.date.year}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _DetailRow(label: 'Ayat dibaca', value: '${day.ayahCount}'),
              _DetailRow(label: 'Rata-rata skor', value: '${day.averageScore}%'),
              _DetailRow(label: 'Bacaan sangat baik', value: '${day.veryGoodCount}'),
              _DetailRow(label: 'Poin akurasi', value: day.accuracyPoints.toStringAsFixed(1)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.border});
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: border),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      );
}

extension<T> on List<T> {
  List<T> takeLast(int count) => skip(length > count ? length - count : 0).toList();
}
