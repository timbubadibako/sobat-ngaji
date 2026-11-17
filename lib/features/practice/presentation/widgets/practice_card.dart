import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/entities/practice_item.dart';

/// Compact & Polished Practice Tile — Identik proporsi tinggi & padding dengan SurahTile di Mushaf Gate.
class PracticeCard extends StatelessWidget {
  const PracticeCard({required this.item, required this.onTap, super.key});

  final PracticeItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLetterDrill = item.tags.contains('letters');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Badge Nomor Surah / Huruf - Ukuran compact 32x32 presisi sama dengan SurahTile
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: isLetterDrill
                  ? Text(
                      item.arabicName.isEmpty ? 'ح' : item.arabicName,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: 'LPMQIsepMisbah',
                        fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A56FF),
                      ),
                    )
                  : Text(
                      '${item.surahNumber}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A56FF),
                      ),
                    ),
            ),
            const SizedBox(width: 12),

            // Info Surah & Deskripsi Ringkas
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.surahName,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.ayahLabel} • ${item.focus}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F172A).withValues(alpha: 0.45),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Kaligrafi Arab Ringkas di Sisi Kanan
            if (!isLetterDrill && item.arabicName.isNotEmpty)
              Text(
                item.arabicName,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'LPMQIsepMisbah',
                  fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A56FF),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A56FF).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${item.estimatedMinutes}m',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A56FF),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}