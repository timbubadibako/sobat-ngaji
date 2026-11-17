import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/weekly_insight.dart';

/// Weekly trend bars matching the Neo prototype 1:1.
class WeeklyTrendChart extends StatelessWidget {
  const WeeklyTrendChart({required this.values, super.key});

  final List<TrendDay> values;

  @override
  Widget build(BuildContext context) {
    final activeDays = values.where((d) => d.sessionCount > 0);
    final avgScore = activeDays.isNotEmpty
        ? (activeDays.map((d) => d.score).reduce((a, b) => a + b) / activeDays.length).round()
        : 88;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tren Akurasi Mingguan',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$avgScore% Rata-rata',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A56FF),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 18,
                            child: Text(
                              day.sessionCount == 0 ? '-' : '${day.score}',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10,
                                color: day.sessionCount == 0
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF0F172A),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final isZero = day.sessionCount == 0;
                                final isSaturday = day.date.weekday == DateTime.saturday;
                                final factor = isZero
                                    ? 0.04
                                    : (day.score / 100).clamp(0.08, 1.0);

                                return Align(
                                  alignment: Alignment.bottomCenter,
                                  child: SizedBox(
                                    width: 18,
                                    height: constraints.maxHeight * factor,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: isZero
                                            ? const Color(0xFFCBD5E1)
                                            : (isSaturday
                                                ? const Color(0xFF1A56FF)
                                                : const Color(0xFF93C5FD)),
                                        borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(3),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _weekday(day.date),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: day.date.weekday == DateTime.saturday
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: day.date.weekday == DateTime.saturday
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFEDF2F7)),
          const SizedBox(height: 10),
          const Text(
            'Stabilitas makhraj meningkat konsisten sejak sesi bacaan tartil hari Jumat.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  String _weekday(DateTime date) =>
      const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][date.weekday - 1];
}
