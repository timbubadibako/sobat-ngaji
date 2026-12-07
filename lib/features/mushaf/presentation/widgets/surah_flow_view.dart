import 'package:flutter/material.dart';

import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/quran_page_model.dart';
import '../../domain/services/tajweed_colorizer.dart';

/// Clean Neo-Glassy Stream View for Verses (Model Yasin / Surah Flow)
/// Inspired by Indonesian Buku Yasin & Modern Quran Reader Apps.
class SurahFlowView extends StatefulWidget {
  const SurahFlowView({
    super.key,
    required this.pageData,
    required this.wordColorOverrides,
    required this.isTajweedAuto,
    required this.selectedWord,
    required this.onWordTap,
    this.showTranslation = true,
    this.currentReadingLocation,
    this.wordEvaluations = const {},
    this.wordDetails = const {},
    this.onPlayAudioVerse,
    this.onDrillAyah,
  });

  final QuranPageData pageData;
  final Map<String, Color> wordColorOverrides;
  final bool isTajweedAuto;
  final bool showTranslation;
  final QuranWord? selectedWord;
  final ValueChanged<QuranWord> onWordTap;
  final String? currentReadingLocation;
  final Map<String, WordFeedbackStatus> wordEvaluations;
  final Map<String, WordEvaluationDetail> wordDetails;
  final void Function(QuranVerse verse)? onPlayAudioVerse;
  final void Function(QuranVerse verse)? onDrillAyah;

  @override
  State<SurahFlowView> createState() => _SurahFlowViewState();
}

class _SurahFlowViewState extends State<SurahFlowView> {
  final Map<String, GlobalKey> _ayahKeys = {};
  String? _lastAutoScrolledVerseKey;

  static const List<String> _fontFallback = [
    'LPMQ',
    'LPMQIsepMisbah',
    'Noto Naskh Arabic',
    'Amiri',
    'Arial',
  ];

  static const Map<String, String> _alFatihahTranslations = {
    '1:1': 'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
    '1:2': 'Segala puji bagi Allah, Tuhan seluruh alam.',
    '1:3': 'Yang Maha Pengasih, Maha Penyayang.',
    '1:4': 'Pemilik hari pembalasan.',
    '1:5': 'Hanya kepada Engkaulah kami menyembah dan hanya kepada Engkaulah kami mohon pertolongan.',
    '1:6': 'Tunjukilah kami jalan yang lurus,',
    '1:7': '(yaitu) jalan orang-orang yang telah Engkau beri nikmat kepadanya; bukan (jalan) mereka yang dimurkai, dan bukan (pula jalan) mereka yang sesat.',
  };

  @override
  void didUpdateWidget(covariant SurahFlowView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final readingLoc = widget.currentReadingLocation;
    if (readingLoc != null && readingLoc != oldWidget.currentReadingLocation) {
      final parts = readingLoc.split(':');
      if (parts.length >= 2) {
        final currentVerseKey = '${parts[0]}:${parts[1]}';
        if (currentVerseKey != _lastAutoScrolledVerseKey) {
          _lastAutoScrolledVerseKey = currentVerseKey;
          _smoothScrollToAyah(currentVerseKey);
        }
      }
    }
  }

  void _smoothScrollToAyah(String verseKey) {
    final key = _ayahKeys[verseKey];
    if (key == null || key.currentContext == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = key.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.28, // Posisikan kartu ayat nyaman di 28% dari atas layar
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final verses = widget.pageData.verses;
    if (verses.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada ayat pada halaman ini.',
          style: TextStyle(fontFamily: 'Inter', color: Color(0xFF64748B)),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // 1. Hero Card: Mode Alir Surah (Identik Card Biru Gradien)
            _buildSurahHeroBanner(context),
            const SizedBox(height: 14),

            // 2. Bismillah Header (jika awal surah atau surah selain At-Taubah)
            if (widget.pageData.isSurahStart && widget.pageData.surahNumber != 9) ...[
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
                  'Halaman ${widget.pageData.pageNumber} • Juz ${widget.pageData.juzNumber}',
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

            // Bottom Inset Padding agar kartu terbawah tidak tertutup Floating Bottom Dock
            const SizedBox(height: 72),
          ],
        ),
      ),
    );
  }

  Widget _buildSurahHeroBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3A8A), // Deep Royal Navy
            Color(0xFF1A56FF), // Electric Cobalt
            Color(0xFF2563EB), // Vivid Blue
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: const Text(
                    'MODE ALIR AYAT (MODEL YASIN)',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.pageData.surahName,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                if (widget.pageData.verses.isNotEmpty)
                  Text(
                    'Ayat ${widget.pageData.verses.first.verseNumber} s.d. ${widget.pageData.verses.last.verseNumber} • Juz ${widget.pageData.juzNumber}',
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
            widget.pageData.surahArabicName,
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
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF1A56FF).withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A56FF).withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 1,
                color: const Color(0xFF1A56FF).withValues(alpha: 0.3),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: Color(0xFF1A56FF),
                ),
              ),
              Container(
                width: 28,
                height: 1,
                color: const Color(0xFF1A56FF).withValues(alpha: 0.3),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'LPMQIsepMisbah',
                fontFamilyFallback: _fontFallback,
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAyahCard(BuildContext context, QuranVerse verse) {
    final isSelected = widget.selectedWord != null &&
        widget.selectedWord!.location.startsWith('${verse.verseKey}:');
    final hasCurrentReading = widget.currentReadingLocation != null &&
        widget.currentReadingLocation!.startsWith('${verse.verseKey}:');

    final translationText = _alFatihahTranslations[verse.verseKey];

    final key = _ayahKeys.putIfAbsent(verse.verseKey, () => GlobalKey());

    return Container(
      key: key,
      margin: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openAyahActionSheet(context, verse),
          child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
              // Baris Atas: [Octagon Kiri] + [Teks Arab Ayat Kanan]
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildAyahEndMarker(verse),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Wrap(
                        alignment: WrapAlignment.start,
                        textDirection: TextDirection.rtl,
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: verse.words.where((w) => w.isWord).map((word) {
                          return _buildWordWidget(word);
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),

              // Baris Bawah: Garis Pembatas Tipis & Terjemahan Ayat
              if (widget.showTranslation && translationText != null) ...[
                const SizedBox(height: 12),
                Container(
                  height: 1,
                  width: double.infinity,
                  color: const Color(0xFFF1F5F9),
                ),
                const SizedBox(height: 10),
                Text(
                  translationText,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

  void _openAyahActionSheet(BuildContext context, QuranVerse verse) {
    final translationText = _alFatihahTranslations[verse.verseKey] ?? '';
    final evaluatedWords = verse.words
        .where((w) => w.isWord && widget.wordEvaluations.containsKey(w.location))
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.65),
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildAyahEndMarker(verse),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Directionality(
                              textDirection: TextDirection.rtl,
                              child: Wrap(
                                alignment: WrapAlignment.start,
                                textDirection: TextDirection.rtl,
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: verse.words.where((w) => w.isWord).map((word) {
                                  return _buildWordWidget(word);
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (translationText.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          height: 1,
                          width: double.infinity,
                          color: const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          translationText,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Color(0xFF1A56FF), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          backgroundColor: const Color(0xFFEFF6FF),
                        ),
                        icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF1A56FF), size: 20),
                        label: const Text(
                          'Dengarkan',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A56FF),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.onPlayAudioVerse?.call(verse);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: const Color(0xFF1A56FF),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
                        label: const Text(
                          'Latih Ayat',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.onDrillAyah?.call(verse);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (evaluatedWords.isNotEmpty) ...[
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Koreksi Fonem & Makhraj',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${evaluatedWords.where((w) => widget.wordEvaluations[w.location] == WordFeedbackStatus.passed).length}/${evaluatedWords.length} Tepat',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 250),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          shrinkWrap: true,
                          itemCount: evaluatedWords.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFFE2E8F0)),
                          itemBuilder: (c, idx) {
                            final w = evaluatedWords[idx];
                            final status = widget.wordEvaluations[w.location]!;
                            final detail = widget.wordDetails[w.location];
                            final score = detail?.similarity.round() ?? (status == WordFeedbackStatus.passed ? 95 : 65);
                            final isPassed = status == WordFeedbackStatus.passed;
                            final isWarn = status == WordFeedbackStatus.tajweedWarn;
                            final badgeColor = isPassed
                                ? const Color(0xFF059669)
                                : (isWarn ? const Color(0xFFD97706) : const Color(0xFFDC2626));
                            final statusLabel = '$score%';

                            final targetPh = detail?.targetPhonemes ?? '';
                            final detectedPh = detail?.detectedPhonemes ?? '';

                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Kata Arab Uthmani
                                  SizedBox(
                                    width: 80,
                                    child: Text(
                                      w.textUthmani,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        fontFamily: 'LPMQIsepMisbah',
                                        fontFamilyFallback: _fontFallback,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Fonem Perbandingan Monospace Bersih
                                  Expanded(
                                    child: (targetPh.isNotEmpty || detectedPh.isNotEmpty)
                                        ? Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  const Text(
                                                    'Target   ',
                                                    style: TextStyle(
                                                      fontFamily: 'Inter',
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w500,
                                                      color: Color(0xFF94A3B8),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Text(
                                                      targetPh.isNotEmpty ? targetPh : '-',
                                                      style: const TextStyle(
                                                        fontFamily: 'LPMQIsepMisbah',
                                                        fontFamilyFallback: _fontFallback,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w600,
                                                        color: Color(0xFF334155),
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Row(
                                                children: [
                                                  const Text(
                                                    'Dibaca ',
                                                    style: TextStyle(
                                                      fontFamily: 'Inter',
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w500,
                                                      color: Color(0xFF94A3B8),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Text(
                                                      detectedPh.isNotEmpty ? detectedPh : '-',
                                                      style: TextStyle(
                                                        fontFamily: 'LPMQIsepMisbah',
                                                        fontFamilyFallback: _fontFallback,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w700,
                                                        color: badgeColor,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          )
                                        : const Text(
                                            'Tidak ada koreksi',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 11,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Badge Status Minimalis
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: badgeColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          statusLabel,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: badgeColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAyahEndMarker(QuranVerse verse) {
    final words = verse.words.where((w) => w.isWord).toList();
    int passedCount = 0;
    int warnCount = 0;
    int totalEvaluated = 0;

    for (final w in words) {
      final status = widget.wordEvaluations[w.location];
      if (status == null ||
          status == WordFeedbackStatus.unrecited ||
          status == WordFeedbackStatus.pending) {
        continue;
      }
      totalEvaluated++;
      if (status == WordFeedbackStatus.passed) passedCount++;
      if (status == WordFeedbackStatus.tajweedWarn) warnCount++;
    }

    final hasScore = totalEvaluated > 0 && words.isNotEmpty;
    final score = hasScore
        ? ((passedCount * 1.0 + warnCount * 0.7) / words.length * 100)
            .round()
            .clamp(0, 100)
        : null;

    final isPassed = score != null && score >= 80;
    final isWarn = score != null && score >= 65 && score < 80;

    final activeColor = hasScore
        ? (isPassed
            ? const Color(0xFF059669)
            : (isWarn ? const Color(0xFFD97706) : const Color(0xFFDC2626)))
        : const Color(0xFF94A3B8);

    final arabicNumber = _toArabicDigits(verse.verseNumber);

    return CustomPaint(
      size: const Size(43, 43),
      painter: _OctagonScorePainter(
        progressPercent: hasScore ? (score! / 100.0) : 0.0,
        activeColor: activeColor,
        baseColor: const Color(0xFFCBD5E1),
      ),
      child: SizedBox(
        width: 43,
        height: 43,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              arabicNumber,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'LPMQIsepMisbah',
                fontFamilyFallback: _fontFallback,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: hasScore ? activeColor : const Color(0xFF334155),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _toArabicDigits(int number) {
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    final str = number.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final code = str.codeUnitAt(i) - 48;
      if (code >= 0 && code <= 9) {
        buffer.write(arabicDigits[code]);
      } else {
        buffer.write(str[i]);
      }
    }
    return buffer.toString();
  }

  Widget _buildWordWidget(QuranWord word) {
    final isSelected = widget.selectedWord?.location == word.location;
    final isCurrentReading = widget.currentReadingLocation == word.location;
    final evalStatus = widget.wordEvaluations[word.location];

    Color textColor;
    if (widget.wordColorOverrides.containsKey(word.location)) {
      textColor = widget.wordColorOverrides[word.location]!;
    } else if (evalStatus != null) {
      textColor = switch (evalStatus) {
        WordFeedbackStatus.passed => const Color(0xFF059669),
        WordFeedbackStatus.tajweedWarn => const Color(0xFFD97706),
        WordFeedbackStatus.makhrajError => const Color(0xFFDC2626),
        _ => const Color(0xFF0F172A),
      };
    } else if (widget.isTajweedAuto) {
      final rule = TajweedColorizer.resolveRule(word);
      textColor = rule.color;
    } else {
      textColor = const Color(0xFF0F172A);
    }

    final displayText = word.textUthmani;

    return Container(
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
    );
  }
}

/// CustomPainter yang menggambar 8 sisi Octagon beraturan.
class _OctagonScorePainter extends CustomPainter {
  const _OctagonScorePainter({
    required this.progressPercent,
    required this.activeColor,
    required this.baseColor,
  });

  final double progressPercent;
  final Color activeColor;
  final Color baseColor;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    const padding = 2.0;

    final w = width - padding * 2;
    final h = height - padding * 2;
    final inset = w * 0.2929;

    final points = <Offset>[
      Offset(padding + inset, padding),
      Offset(padding + w - inset, padding),
      Offset(padding + w, padding + inset),
      Offset(padding + w, padding + h - inset),
      Offset(padding + w - inset, padding + h),
      Offset(padding + inset, padding + h),
      Offset(padding, padding + h - inset),
      Offset(padding, padding + inset),
    ];

    final fillPath = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < 8; i++) {
      fillPath.lineTo(points[i].dx, points[i].dy);
    }
    fillPath.close();

    final fillPaint = Paint()
      ..color = activeColor.withValues(alpha: progressPercent > 0 ? 0.08 : 0.03)
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    const innerMargin = 3.2;
    final innerW = w - innerMargin * 2;
    final innerH = h - innerMargin * 2;
    final innerInset = innerW * 0.2929;
    final innerLeft = padding + innerMargin;
    final innerTop = padding + innerMargin;

    final innerPoints = <Offset>[
      Offset(innerLeft + innerInset, innerTop),
      Offset(innerLeft + innerW - innerInset, innerTop),
      Offset(innerLeft + innerW, innerTop + innerInset),
      Offset(innerLeft + innerW, innerTop + innerH - innerInset),
      Offset(innerLeft + innerW - innerInset, innerTop + innerH),
      Offset(innerLeft + innerInset, innerTop + innerH),
      Offset(innerLeft, innerTop + innerH - innerInset),
      Offset(innerLeft, innerTop + innerInset),
    ];

    final innerPath = Path()..moveTo(innerPoints[0].dx, innerPoints[0].dy);
    for (int i = 1; i < 8; i++) {
      innerPath.lineTo(innerPoints[i].dx, innerPoints[i].dy);
    }
    innerPath.close();

    final innerBorderPaint = Paint()
      ..color = activeColor.withValues(alpha: progressPercent > 0 ? 0.35 : 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawPath(innerPath, innerBorderPaint);

    final nodePaint = Paint()
      ..color = activeColor.withValues(alpha: progressPercent > 0 ? 0.65 : 0.3)
      ..style = PaintingStyle.fill;
    final centerX = width / 2;
    final centerY = height / 2;
    final nodeDist = (w / 2) - 0.5;

    canvas.drawCircle(Offset(centerX, centerY - nodeDist), 1.2, nodePaint);
    canvas.drawCircle(Offset(centerX, centerY + nodeDist), 1.2, nodePaint);
    canvas.drawCircle(Offset(centerX - nodeDist, centerY), 1.2, nodePaint);
    canvas.drawCircle(Offset(centerX + nodeDist, centerY), 1.2, nodePaint);

    final basePaint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    const segmentWeight = 1.0 / 8.0;

    for (int i = 0; i < 8; i++) {
      final p1 = points[i];
      final p2 = points[(i + 1) % 8];

      canvas.drawLine(p1, p2, basePaint);

      final segmentStart = i * segmentWeight;
      if (progressPercent > segmentStart) {
        final ratio = ((progressPercent - segmentStart) / segmentWeight).clamp(0.0, 1.0);
        final currentEnd = Offset(
          p1.dx + (p2.dx - p1.dx) * ratio,
          p1.dy + (p2.dy - p1.dy) * ratio,
        );
        canvas.drawLine(p1, currentEnd, activePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OctagonScorePainter oldDelegate) {
    return oldDelegate.progressPercent != progressPercent ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.baseColor != baseColor;
  }
}
