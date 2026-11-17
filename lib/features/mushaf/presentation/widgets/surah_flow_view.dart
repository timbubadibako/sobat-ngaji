import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/quran_page_model.dart';
import '../../domain/services/tajweed_colorizer.dart';

/// Clean Neo-Glassy Stream View for Verses (Model Yasin / Surah Flow)
/// Inspired by Indonesian Buku Yasin & Modern Quran Reader Apps.
class SurahFlowView extends StatelessWidget {
  const SurahFlowView({
    super.key,
    required this.pageData,
    required this.wordColorOverrides,
    required this.isTajweedAuto,
    required this.selectedWord,
    required this.onWordTap,
    this.currentReadingLocation,
    this.wordEvaluations = const {},
    this.onPlayAudioVerse,
  });

  final QuranPageData pageData;
  final Map<String, Color> wordColorOverrides;
  final bool isTajweedAuto;
  final QuranWord? selectedWord;
  final ValueChanged<QuranWord> onWordTap;
  final String? currentReadingLocation;
  final Map<String, WordFeedbackStatus> wordEvaluations;
  final void Function(QuranVerse verse)? onPlayAudioVerse;

  static const List<String> _fontFallback = [
    'LPMQ',
    'LPMQIsepMisbah',
    'Noto Naskh Arabic',
    'Amiri',
    'Arial',
  ];

  @override
  Widget build(BuildContext context) {
    final verses = pageData.verses;
    if (verses.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada ayat pada halaman ini.',
          style: TextStyle(fontFamily: 'Inter', color: Color(0xFF64748B)),
        ),
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        // 1. Hero Card: Mode Alir Surah (Identik Card Biru Gradien)
        _buildSurahHeroBanner(context),
        const SizedBox(height: 14),

        // 2. Bismillah Header (jika awal surah atau surah selain At-Taubah)
        if (pageData.isSurahStart && pageData.surahNumber != 9) ...[
          _buildBismillahCard(),
          const SizedBox(height: 14),
        ],

        // 3. Section Label Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'DAFTAR AYAT MENGALIR',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Color(0xFF64748B),
              ),
            ),
            Text(
              'Halaman ${pageData.pageNumber} • Juz ${pageData.juzNumber}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 4. Daftar Kartu Ayat Mengalir
        for (final verse in verses) ...[
          _buildAyahCard(context, verse),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildSurahHeroBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A56FF), Color(0xFF38BDF8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'MODE ALIR AYAT (MODEL YASIN)',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  pageData.surahName,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                if (pageData.verses.isNotEmpty)
                  Text(
                    'Ayat ${pageData.verses.first.verseNumber} s.d. ${pageData.verses.last.verseNumber} • Juz ${pageData.juzNumber}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            pageData.surahArabicName,
            style: const TextStyle(
              fontFamily: 'LPMQIsepMisbah',
              fontFamilyFallback: _fontFallback,
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBismillahCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1A56FF).withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Text(
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'LPMQIsepMisbah',
          fontFamilyFallback: _fontFallback,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1A56FF),
        ),
      ),
    );
  }

  Widget _buildAyahCard(BuildContext context, QuranVerse verse) {
    final isSelected = selectedWord != null && selectedWord!.location.startsWith('${verse.verseKey}:');
    final hasCurrentReading = currentReadingLocation != null &&
        currentReadingLocation!.startsWith('${verse.verseKey}:');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (isSelected || hasCurrentReading)
              ? const Color(0xFF1A56FF)
              : const Color(0xFFE2E8F0),
          width: (isSelected || hasCurrentReading) ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: (isSelected || hasCurrentReading)
                ? const Color(0xFF1A56FF).withValues(alpha: 0.08)
                : const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: (isSelected || hasCurrentReading) ? 16 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card Ayat: [Badge No] ... [Qari / Audio Action]
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF1A56FF).withValues(alpha: 0.2)),
                ),
                child: Text(
                  '${verse.verseNumber}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A56FF),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      verse.verseKey,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                  if (onPlayAudioVerse != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.volume_up_rounded, size: 18),
                      color: const Color(0xFF1A56FF),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFEFF6FF),
                        padding: const EdgeInsets.all(6),
                        minimumSize: const Size(30, 30),
                      ),
                      tooltip: 'Dengarkan Ayat Ini',
                      onPressed: () => onPlayAudioVerse!(verse),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              alignment: WrapAlignment.start,
              textDirection: TextDirection.rtl,
              spacing: 6,
              runSpacing: 4,
              children: verse.words.map((word) {
                return _buildWordWidget(word);
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Tag Kaidah Tajwid Singkat
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF1A56FF).withValues(alpha: 0.16)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.touch_app_rounded, size: 11, color: Color(0xFF1A56FF)),
                    const SizedBox(width: 4),
                    Text(
                      'Ketuk kata untuk cek makhraj (${verse.words.where((w) => w.isWord).length} kata)',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A56FF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWordWidget(QuranWord word) {
    final isSelected = selectedWord?.location == word.location;
    final isCurrentReading = currentReadingLocation == word.location;
    final evalStatus = wordEvaluations[word.location];

    Color textColor;
    if (wordColorOverrides.containsKey(word.location)) {
      textColor = wordColorOverrides[word.location]!;
    } else if (evalStatus != null) {
      textColor = switch (evalStatus) {
        WordFeedbackStatus.passed => const Color(0xFF059669),
        WordFeedbackStatus.tajweedWarn => const Color(0xFFD97706),
        WordFeedbackStatus.makhrajError => const Color(0xFFDC2626),
        _ => const Color(0xFF0F172A),
      };
    } else if (isTajweedAuto) {
      final rule = TajweedColorizer.resolveRule(word);
      textColor = rule.color;
    } else {
      textColor = const Color(0xFF0F172A);
    }

    final displayText = word.textUthmani;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onWordTap(word),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: isCurrentReading
                ? const Color(0xFFCDF22B).withValues(alpha: 0.45)
                : isSelected
                    ? const Color(0xFF1A56FF).withValues(alpha: 0.14)
                    : null,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            displayText,
            style: TextStyle(
              fontFamily: 'LPMQIsepMisbah',
              fontFamilyFallback: _fontFallback,
              fontSize: 27,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
