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
    this.wordDetails = const {},
    required this.isOddPage,
    required this.onOpenTajweedLegend,
    this.sheetAlignment = Alignment.center,
  });

  final QuranPageData data;
  final Map<String, Color> wordColorOverrides;
  final bool isTajweedAuto;
  final QuranWord? selectedWord;
  final ValueChanged<QuranWord> onWordTap;
  final String? currentReadingLocation;
  final Map<String, WordFeedbackStatus> wordEvaluations;
  final Map<String, WordEvaluationDetail> wordDetails;
  final bool isOddPage;
  final VoidCallback onOpenTajweedLegend;
  final Alignment sheetAlignment;

  @override
  Widget build(BuildContext context) {
    final outerFrame = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFC29B38).withValues(alpha: 0.45),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.14),
            width: 0.9,
          ),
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
                wordDetails: wordDetails,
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
      ),
    );

    // Mushaf Pojok Kemenag outer-margin Ruku' / Hizb medallion (left on odd pages, right on even pages)
    final sideMedallion = Container(
      width: 22,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFFC29B38).withValues(alpha: 0.65),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Text(
        'ع',
        style: TextStyle(
          fontFamily: 'LPMQ',
          fontSize: 13,
          height: 1.0,
          color: Color(0xFF92400E),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Rasio proporsional Mushaf Pojok (~0.62x tinggi, max 440dp per lembar)
        // agar jarak antar kata tetap rapat alami dan ruang berlebih jadi margin tepi layar.
        final maxSheetWidth = constraints.hasBoundedHeight
            ? (constraints.maxHeight * 0.62).clamp(290.0, 440.0)
            : 440.0;

        // Di kitab mushaf RTL: halaman ganjil ada di sisi KANAN (margin luar = kanan),
        // halaman genap ada di sisi KIRI (margin luar = kiri).
        return Align(
          alignment: sheetAlignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxSheetWidth),
            child: Padding(
              padding: EdgeInsets.only(
                left: isOddPage ? 0 : 12,
                right: isOddPage ? 12 : 0,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  outerFrame,
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: isOddPage ? null : -11,
                    right: isOddPage ? -11 : null,
                    child: Center(child: sideMedallion),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
