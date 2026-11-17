import 'package:flutter/material.dart';
import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/quran_page_model.dart';
import 'mushaf_page_text_view.dart';

/// Single Mushaf Page Canvas Card (15 lines fitted layout with standard Kemenag headers & footers)
class MushafPageCard extends StatelessWidget {
  const MushafPageCard({
    super.key,
    required this.data,
    required this.wordColorOverrides,
    required this.isTajweedAuto,
    required this.selectedWord,
    required this.onWordTap,
    required this.currentReadingLocation,
    required this.wordEvaluations,
    required this.isOddPage,
    required this.onOpenTajweedLegend,
  });

  final QuranPageData data;
  final Map<String, Color> wordColorOverrides;
  final bool isTajweedAuto;
  final QuranWord? selectedWord;
  final ValueChanged<QuranWord> onWordTap;
  final String? currentReadingLocation;
  final Map<String, WordFeedbackStatus> wordEvaluations;
  final bool isOddPage;
  final VoidCallback onOpenTajweedLegend;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF1A56FF).withValues(alpha: 0.12),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top mushaf header bar (inside frame)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: const Color(0xFFC29B38).withValues(alpha: 0.2),
                  width: 1.0,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Sisi Kiri: Juz
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Juz ${data.juzNumber}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),

                // Sisi Kanan: Nama Surat Arab + Nomor Surat
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC29B38).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color:
                              const Color(0xFFC29B38).withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        'Surat ${data.surahNumber}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF78350F),
                        ),
                      ),
                    ),
                    Text(
                      data.surahArabicName.isNotEmpty
                          ? data.surahArabicName
                          : data.surahName,
                      style: const TextStyle(
                        fontFamily: 'LPMQ',
                        fontFamilyFallback: [
                          'LPMQIsepMisbah',
                          'Noto Naskh Arabic',
                          'Amiri'
                        ],
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 15-line text canvas
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: MushafPageTextView(
                pageData: data,
                wordColorOverrides: wordColorOverrides,
                isTajweedAuto: isTajweedAuto,
                selectedWord: selectedWord,
                onWordTap: onWordTap,
                currentReadingLocation: currentReadingLocation,
                wordEvaluations: wordEvaluations,
              ),
            ),
          ),

          // Bottom mushaf inner footer with OP1. Cobalt Cartouche & Mini Tajweed Legend Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: const Color(0xFF1A56FF).withValues(alpha: 0.12),
                  width: 1,
                ),
              ),
            ),
            child: _buildMushafInnerFooter(data.pageNumber, isOddPage),
          ),
        ],
      ),
    );
  }

  Widget _buildMushafInnerFooter(int pageNumber, bool isOdd) {
    final cartoucheWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF), // Electric Blue Light Tint
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF1A56FF).withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '❖',
            style: TextStyle(fontSize: 10, color: Color(0xFF1A56FF)),
          ),
          const SizedBox(width: 5),
          Text(
            'Hal. $pageNumber',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A56FF),
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            '❖',
            style: TextStyle(fontSize: 10, color: Color(0xFF1A56FF)),
          ),
        ],
      ),
    );

    final miniLegendWidget = GestureDetector(
      onTap: onOpenTajweedLegend,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: Colors.transparent,
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MiniTajweedPill(
              label: 'Mad',
              bgColor: Color(0x1FEF4444),
              textColor: Color(0xFFDC2626),
              borderColor: Color(0x40EF4444),
            ),
            SizedBox(width: 4),
            _MiniTajweedPill(
              label: 'Ghunnah',
              bgColor: Color(0x24F59E0B),
              textColor: Color(0xFFD97706),
              borderColor: Color(0x48F59E0B),
            ),
            SizedBox(width: 4),
            _MiniTajweedPill(
              label: 'Ikhfa',
              bgColor: Color(0x2410B981),
              textColor: Color(0xFF059669),
              borderColor: Color(0x4810B981),
            ),
            SizedBox(width: 4),
            _MiniTajweedPill(
              label: 'Idgham',
              bgColor: Color(0x240EA5E9),
              textColor: Color(0xFF0284C7),
              borderColor: Color(0x480EA5E9),
            ),
          ],
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: isOdd
          ? [miniLegendWidget, cartoucheWidget]
          : [cartoucheWidget, miniLegendWidget],
    );
  }
}

class _MiniTajweedPill extends StatelessWidget {
  const _MiniTajweedPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
    required this.borderColor,
  });

  final String label;
  final Color bgColor;
  final Color textColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
