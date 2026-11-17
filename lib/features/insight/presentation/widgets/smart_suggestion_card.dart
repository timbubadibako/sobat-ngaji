import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/weekly_insight.dart';

/// Actionable next-practice suggestion matching the Neo prototype with left accent bar.
class SmartSuggestionCard extends StatelessWidget {
  const SmartSuggestionCard({required this.recommendation, super.key});

  final PracticeRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    final letter = recommendation.letter.isEmpty ? 'ض' : recommendation.letter;
    final isDhad = letter == 'ض';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            // Left Accent Strip (3.5dp Electric Cobalt)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3.5,
              child: const ColoredBox(color: Color(0xFF1A56FF)),
            ),

            // Card Body Content
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Label Row
                  Row(
                    children: [
                      const Icon(
                        Icons.adjust_rounded,
                        size: 15,
                        color: Color(0xFF1A56FF),
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'FOKUS PERBAIKAN',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A56FF),
                            letterSpacing: 0.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFFEDD5)),
                        ),
                        child: const Text(
                          'Skor 42%',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFC2410C),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Content Row: Letter Glyph Box + Title
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFEFF4FF), Color(0xFFDBEAFE)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFBFDBFE),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1A56FF).withValues(alpha: 0.15),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          letter,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontFamily: 'LPMQIsepMisbah',
                            fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                            color: Color(0xFF1A56FF),
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isDhad
                                  ? 'Huruf Dhad (ض) • Tepi Lidah'
                                  : 'Huruf $letter • Makhraj Terarah',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Target latihan harian: ${recommendation.durationMinutes} menit',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Text(
                    isDhad
                        ? 'Artikulasi tepi lidah pada Surah Al-Fatihah dan Al-Baqarah terdeteksi melemah saat wasal. Pastikan sisi lidah menempel rapat pada dinding gigi geraham atas.'
                        : recommendation.instruction,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF334155),
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Full-width CTA button
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1A56FF),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () => context.go('/practice'),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: Text(
                        'Latih Huruf $letter Sekarang',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
