import 'package:flutter/material.dart';

import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/quran_page_model.dart';

/// Modal bottom sheet presenting academic and empirical recitation summary (PER, CER, Latency, Coverage).
class PageRecitationSummarySheet extends StatelessWidget {
  const PageRecitationSummarySheet({
    super.key,
    required this.readingState,
    required this.pageData,
    required this.onClose,
    required this.onNextPage,
  });

  final PageReadingState readingState;
  final QuranPageData pageData;
  final VoidCallback onClose;
  final VoidCallback onNextPage;

  @override
  Widget build(BuildContext context) {
    final compositeScore = readingState.compositeScore;
    final coverage = readingState.pageCoverage.round();
    final minutes = readingState.elapsed.inMinutes;
    final seconds = readingState.elapsed.inSeconds % 60;
    final timeStr = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    final metrics = readingState.metrics;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header: Alhamdulillah
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A56FF).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: Color(0xFF1A56FF), size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Alhamdulillah! Sesi Selesai',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Halaman ${pageData.pageNumber} • ${pageData.surahName}',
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
              // Composite Score Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: compositeScore >= 80 ? const Color(0xFFEFFDF5) : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: compositeScore >= 80 ? const Color(0xFF10B981) : const Color(0xFF1A56FF),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '$compositeScore',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: compositeScore >= 80 ? const Color(0xFF059669) : const Color(0xFF1A56FF),
                      ),
                    ),
                    Text(
                      'Skor',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: compositeScore >= 80 ? const Color(0xFF059669) : const Color(0xFF1A56FF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Primary Practice Metrics Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricColumn('Cakupan Lembar', '$coverage%', const Color(0xFF16A34A)),
                Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                _buildMetricColumn('Durasi', timeStr, const Color(0xFF1E293B)),
                Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                _buildMetricColumn(
                  'Kata Terbaca',
                  '${readingState.wordsPassed}/${readingState.totalWords}',
                  const Color(0xFF0284C7),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Academic Research Sequence Alignment Metrics (PER, CER, WER, Latency)
          if (metrics != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.biotech_rounded, size: 16, color: Color(0xFF1E293B)),
                      SizedBox(width: 6),
                      Text(
                        'Evaluasi Algoritma Sekuensial (AI Model)',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSubMetricItem('PER (Phoneme)', metrics.perPercent, const Color(0xFFD97706)),
                      _buildSubMetricItem('CER (Character)', metrics.cerPercent, const Color(0xFF0284C7)),
                      _buildSubMetricItem('WER (Word)', metrics.werPercent, const Color(0xFF7C3AED)),
                      _buildSubMetricItem('Latensi Inferensi', metrics.latencyFormatted, const Color(0xFF059669)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Zen Note
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.spa_rounded, size: 16, color: Color(0xFF059669)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Streaming Alignment aktif: AI mencocokkan transkripsi fonem per-kata secara realtime.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF065F46), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  onPressed: onClose,
                  child: const Text(
                    'Tinjau Halaman Ini',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    backgroundColor: const Color(0xFF1A56FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: onNextPage,
                  child: const Text(
                    'Lanjut Halaman',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildSubMetricItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
