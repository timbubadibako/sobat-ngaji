import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/weekly_insight.dart';

/// Weekly recitation consistency track (7-day streak) with warm flame-amber styling.
class ReadingActivityHeatmap extends StatelessWidget {
  const ReadingActivityHeatmap({required this.days, super.key});

  final List<ActivityDay> days;

  @override
  Widget build(BuildContext context) {
    // Ambil 7 hari terakhir untuk pekan ini
    final weekDays = days.length > 7
        ? days.sublist(days.length - 7)
        : days.toList();
    final activeCount = weekDays.where((d) => d.ayahCount > 0).length;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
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
                Icons.local_fire_department_rounded,
                color: Color(0xFFEA580C),
                size: 20,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 13,
                      color: Color(0xFFEA580C),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$activeCount Hari Streak',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFC2410C),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Target: 15 menit tilawah atau 1 ruku\' per hari',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 16),

          // 7 Days Horizontal Track Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int i = 0; i < 7; i++)
                _buildDayColumn(
                  dayData: i < weekDays.length ? weekDays[i] : null,
                  dayIndex: i,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayColumn({
    required ActivityDay? dayData,
    required int dayIndex,
  }) {
    final dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Ahd'];
    final name = dayNames[dayIndex % 7];

    final bool isDone = dayData != null && dayData.ayahCount > 0;
    final int minutes = dayData != null && dayData.ayahCount > 0
        ? (dayData.ayahCount * 2).clamp(10, 45)
        : 0;

    return Column(
      children: [
        Text(
          name,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: isDone ? FontWeight.w800 : FontWeight.w600,
            color: isDone ? const Color(0xFF0F172A) : const Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: isDone
                ? const LinearGradient(
                    colors: [Color(0xFFFB923C), Color(0xFFEA580C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isDone ? null : const Color(0xFFF1F5F9),
            shape: BoxShape.circle,
            border: Border.all(
              color: isDone ? const Color(0xFFEA580C) : const Color(0xFFE2E8F0),
              width: isDone ? 1.5 : 1.0,
            ),
            boxShadow: isDone
                ? [
                    BoxShadow(
                      color: const Color(0xFFEA580C).withValues(alpha: 0.28),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: isDone
              ? const Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: Colors.white,
                )
              : const Text(
                  '-',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          isDone ? '${minutes}m' : 'Libur',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight: isDone ? FontWeight.w700 : FontWeight.w500,
            color: isDone ? const Color(0xFFEA580C) : const Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }
}
