import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/quran_page_model.dart';

final quranPageRepositoryProvider = Provider<QuranPageRepository>((ref) {
  return QuranPageRepository();
});

/// Repository for fetching full Mushaf pages with word-by-word tokens from Quran.com v4.
class QuranPageRepository {
  QuranPageRepository({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://api.quran.com/api/v4',
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 12),
                headers: {
                  'Accept': 'application/json',
                  'User-Agent': 'SobatNgaji/1.0 (Mobile App; Flutter)',
                },
              ),
            );

  final Dio _dio;
  final Map<int, QuranPageData> _memoryCache = {};

  /// Fetch page data for page [pageNumber] (1 to 604).
  Future<QuranPageData> getPage(int pageNumber) async {
    if (_memoryCache.containsKey(pageNumber)) {
      return _memoryCache[pageNumber]!;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/verses/by_page/$pageNumber',
        queryParameters: {
          'words': 'true',
          'word_fields': 'text_uthmani,location,line_number,text_uthmani_tajweed,code_v1,code_v2',
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final versesRaw = response.data!['verses'] as List<dynamic>? ?? [];
        final verses = versesRaw
            .map((v) => QuranVerse.fromJson(v as Map<String, dynamic>))
            .toList();

        final pageData = _buildPageData(pageNumber, verses);
        _memoryCache[pageNumber] = pageData;
        return pageData;
      }
    } catch (e) {
      debugPrint('[QuranPageRepository] Error fetching page $pageNumber: $e');
      final fallback = _getBundledFallback(pageNumber);
      if (fallback != null) {
        return fallback;
      }
      rethrow;
    }

    throw Exception('Failed to load Quran page $pageNumber');
  }

  QuranPageData _buildPageData(int pageNumber, List<QuranVerse> verses) {
    int juz = 1;
    int surahNumber = 1;
    bool isSurahStart = false;

    if (verses.isNotEmpty) {
      final firstVerse = verses.first;
      juz = firstVerse.juzNumber;
      surahNumber = firstVerse.surahNumber;
      isSurahStart = firstVerse.verseNumber == 1;
    }

    return QuranPageData(
      pageNumber: pageNumber,
      juzNumber: juz,
      surahNumber: surahNumber,
      surahName: QuranSurahTable.getSurahName(surahNumber),
      surahArabicName: QuranSurahTable.getArabicName(surahNumber),
      isSurahStart: isSurahStart,
      verses: verses,
    );
  }

  QuranPageData _getBundledFallback(int pageNumber) {
    if (pageNumber == 1) {
      return _page1Fallback;
    } else if (pageNumber == 2) {
      return _page2Fallback;
    } else if (pageNumber == 4) {
      return _page4Fallback;
    }
    return _generateFallbackForPage(pageNumber);
  }

  QuranPageData _generateFallbackForPage(int pageNumber) {
    final clamped = pageNumber.clamp(1, 604);
    final approxJuz = ((clamped - 1) ~/ 20 + 1).clamp(1, 30);
    return QuranPageData(
      pageNumber: clamped,
      juzNumber: approxJuz,
      surahNumber: 2,
      surahName: 'Al-Baqarah',
      surahArabicName: 'سُورَةُ البَقَرَةِ',
      isSurahStart: false,
      verses: [
        QuranVerse(
          id: clamped * 10,
          verseNumber: 1,
          verseKey: '2:1',
          juzNumber: approxJuz,
          pageNumber: clamped,
          words: [
            QuranWord(
              id: clamped * 100 + 1,
              location: '2:1:1',
              lineNumber: 1,
              textUthmani: 'الٓمٓ',
              charTypeName: 'word',
            ),
            QuranWord(
              id: clamped * 100 + 2,
              location: '2:1:2',
              lineNumber: 1,
              textUthmani: '١',
              charTypeName: 'end',
            ),
          ],
        ),
      ],
    );
  }

  static final QuranPageData _page1Fallback = QuranPageData(
    pageNumber: 1,
    juzNumber: 1,
    surahNumber: 1,
    surahName: 'Al-Fatihah',
    surahArabicName: 'سُورَةُ الْفَاتِحَةِ',
    isSurahStart: true,
    verses: [
QuranVerse(id: 1, verseNumber: 1, verseKey: '1:1', juzNumber: 1, pageNumber: 1, words: [
const QuranWord(id: 1, location: '1:1:1', lineNumber: 2, textUthmani: 'بِسْمِ', charTypeName: 'word'),
const QuranWord(id: 2, location: '1:1:2', lineNumber: 2, textUthmani: 'ٱللَّهِ', charTypeName: 'word'),
const QuranWord(id: 3, location: '1:1:3', lineNumber: 2, textUthmani: 'ٱلرَّحْمَـٰنِ', charTypeName: 'word'),
const QuranWord(id: 4, location: '1:1:4', lineNumber: 2, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
const QuranWord(id: 5, location: '1:1:5', lineNumber: 2, textUthmani: '١', charTypeName: 'end'),
]),
QuranVerse(id: 2, verseNumber: 2, verseKey: '1:2', juzNumber: 1, pageNumber: 1, words: [
const QuranWord(id: 1130, location: '1:2:1', lineNumber: 3, textUthmani: 'ٱلْحَمْدُ', charTypeName: 'word'),
const QuranWord(id: 1131, location: '1:2:2', lineNumber: 3, textUthmani: 'لِلَّهِ', charTypeName: 'word'),
const QuranWord(id: 1132, location: '1:2:3', lineNumber: 3, textUthmani: 'رَبِّ', charTypeName: 'word'),
const QuranWord(id: 1133, location: '1:2:4', lineNumber: 3, textUthmani: 'ٱلْعَـٰلَمِينَ', charTypeName: 'word'),
const QuranWord(id: 1134, location: '1:2:5', lineNumber: 3, textUthmani: '٢', charTypeName: 'end'),
]),
QuranVerse(id: 3, verseNumber: 3, verseKey: '1:3', juzNumber: 1, pageNumber: 1, words: [
const QuranWord(id: 2953, location: '1:3:1', lineNumber: 4, textUthmani: 'ٱلرَّحْمَـٰنِ', charTypeName: 'word'),
const QuranWord(id: 2954, location: '1:3:2', lineNumber: 4, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
const QuranWord(id: 2955, location: '1:3:3', lineNumber: 4, textUthmani: '٣', charTypeName: 'end'),
]),
QuranVerse(id: 4, verseNumber: 4, verseKey: '1:4', juzNumber: 1, pageNumber: 1, words: [
const QuranWord(id: 3252, location: '1:4:1', lineNumber: 4, textUthmani: 'مَـٰلِكِ', charTypeName: 'word'),
const QuranWord(id: 3253, location: '1:4:2', lineNumber: 4, textUthmani: 'يَوْمِ', charTypeName: 'word'),
const QuranWord(id: 3254, location: '1:4:3', lineNumber: 4, textUthmani: 'ٱلدِّينِ', charTypeName: 'word'),
const QuranWord(id: 3255, location: '1:4:4', lineNumber: 4, textUthmani: '٤', charTypeName: 'end'),
]),
QuranVerse(id: 5, verseNumber: 5, verseKey: '1:5', juzNumber: 1, pageNumber: 1, words: [
const QuranWord(id: 5334, location: '1:5:1', lineNumber: 5, textUthmani: 'إِيَّاكَ', charTypeName: 'word'),
const QuranWord(id: 5335, location: '1:5:2', lineNumber: 5, textUthmani: 'نَعْبُدُ', charTypeName: 'word'),
const QuranWord(id: 5336, location: '1:5:3', lineNumber: 5, textUthmani: 'وَإِيَّاكَ', charTypeName: 'word'),
const QuranWord(id: 5337, location: '1:5:4', lineNumber: 5, textUthmani: 'نَسْتَعِينُ', charTypeName: 'word'),
const QuranWord(id: 5338, location: '1:5:5', lineNumber: 5, textUthmani: '٥', charTypeName: 'end'),
]),
QuranVerse(id: 6, verseNumber: 6, verseKey: '1:6', juzNumber: 1, pageNumber: 1, words: [
const QuranWord(id: 6844, location: '1:6:1', lineNumber: 5, textUthmani: 'ٱهْدِنَا', charTypeName: 'word'),
const QuranWord(id: 6845, location: '1:6:2', lineNumber: 6, textUthmani: 'ٱلصِّرَٰطَ', charTypeName: 'word'),
const QuranWord(id: 6846, location: '1:6:3', lineNumber: 6, textUthmani: 'ٱلْمُسْتَقِيمَ', charTypeName: 'word'),
const QuranWord(id: 6847, location: '1:6:4', lineNumber: 6, textUthmani: '٦', charTypeName: 'end'),
]),
QuranVerse(id: 7, verseNumber: 7, verseKey: '1:7', juzNumber: 1, pageNumber: 1, words: [
const QuranWord(id: 8411, location: '1:7:1', lineNumber: 6, textUthmani: 'صِرَٰطَ', charTypeName: 'word'),
const QuranWord(id: 8412, location: '1:7:2', lineNumber: 6, textUthmani: 'ٱلَّذِينَ', charTypeName: 'word'),
const QuranWord(id: 8413, location: '1:7:3', lineNumber: 6, textUthmani: 'أَنْعَمْتَ', charTypeName: 'word'),
const QuranWord(id: 8414, location: '1:7:4', lineNumber: 7, textUthmani: 'عَلَيْهِمْ', charTypeName: 'word'),
const QuranWord(id: 8415, location: '1:7:5', lineNumber: 7, textUthmani: 'غَيْرِ', charTypeName: 'word'),
const QuranWord(id: 8416, location: '1:7:6', lineNumber: 7, textUthmani: 'ٱلْمَغْضُوبِ', charTypeName: 'word'),
const QuranWord(id: 8417, location: '1:7:7', lineNumber: 7, textUthmani: 'عَلَيْهِمْ', charTypeName: 'word'),
const QuranWord(id: 8418, location: '1:7:8', lineNumber: 8, textUthmani: 'وَلَا', charTypeName: 'word'),
const QuranWord(id: 8419, location: '1:7:9', lineNumber: 8, textUthmani: 'ٱلضَّآلِّينَ', charTypeName: 'word'),
const QuranWord(id: 8420, location: '1:7:10', lineNumber: 8, textUthmani: '٧', charTypeName: 'end'),
]),
    ],
  );

  static final QuranPageData _page2Fallback = QuranPageData(
    pageNumber: 2,
    juzNumber: 1,
    surahNumber: 2,
    surahName: 'Al-Baqarah',
    surahArabicName: 'سُورَةُ البَقَرَةِ',
    isSurahStart: true,
    verses: [
QuranVerse(id: 8, verseNumber: 1, verseKey: '2:1', juzNumber: 1, pageNumber: 2, words: [
const QuranWord(id: 11, location: '2:1:1', lineNumber: 3, textUthmani: 'الٓمٓ', charTypeName: 'word'),
const QuranWord(id: 12, location: '2:1:2', lineNumber: 3, textUthmani: '١', charTypeName: 'end'),
]),
QuranVerse(id: 9, verseNumber: 2, verseKey: '2:2', juzNumber: 1, pageNumber: 2, words: [
const QuranWord(id: 1195, location: '2:2:1', lineNumber: 3, textUthmani: 'ذَٰلِكَ', charTypeName: 'word'),
const QuranWord(id: 1196, location: '2:2:2', lineNumber: 3, textUthmani: 'ٱلْكِتَـٰبُ', charTypeName: 'word'),
const QuranWord(id: 1197, location: '2:2:3', lineNumber: 3, textUthmani: 'لَا', charTypeName: 'word'),
const QuranWord(id: 1198, location: '2:2:4', lineNumber: 3, textUthmani: 'رَيْبَ ۛ', charTypeName: 'word'),
const QuranWord(id: 1200, location: '2:2:5', lineNumber: 3, textUthmani: 'فِيهِ ۛ', charTypeName: 'word'),
const QuranWord(id: 1202, location: '2:2:6', lineNumber: 3, textUthmani: 'هُدًۭى', charTypeName: 'word'),
const QuranWord(id: 1203, location: '2:2:7', lineNumber: 4, textUthmani: 'لِّلْمُتَّقِينَ', charTypeName: 'word'),
const QuranWord(id: 1204, location: '2:2:8', lineNumber: 4, textUthmani: '٢', charTypeName: 'end'),
]),
QuranVerse(id: 10, verseNumber: 3, verseKey: '2:3', juzNumber: 1, pageNumber: 2, words: [
const QuranWord(id: 2630, location: '2:3:1', lineNumber: 4, textUthmani: 'ٱلَّذِينَ', charTypeName: 'word'),
const QuranWord(id: 2631, location: '2:3:2', lineNumber: 4, textUthmani: 'يُؤْمِنُونَ', charTypeName: 'word'),
const QuranWord(id: 2632, location: '2:3:3', lineNumber: 4, textUthmani: 'بِٱلْغَيْبِ', charTypeName: 'word'),
const QuranWord(id: 2633, location: '2:3:4', lineNumber: 4, textUthmani: 'وَيُقِيمُونَ', charTypeName: 'word'),
const QuranWord(id: 2634, location: '2:3:5', lineNumber: 4, textUthmani: 'ٱلصَّلَوٰةَ', charTypeName: 'word'),
const QuranWord(id: 2635, location: '2:3:6', lineNumber: 5, textUthmani: 'وَمِمَّا', charTypeName: 'word'),
const QuranWord(id: 2636, location: '2:3:7', lineNumber: 5, textUthmani: 'رَزَقْنَـٰهُمْ', charTypeName: 'word'),
const QuranWord(id: 2637, location: '2:3:8', lineNumber: 5, textUthmani: 'يُنفِقُونَ', charTypeName: 'word'),
const QuranWord(id: 2638, location: '2:3:9', lineNumber: 5, textUthmani: '٣', charTypeName: 'end'),
]),
QuranVerse(id: 11, verseNumber: 4, verseKey: '2:4', juzNumber: 1, pageNumber: 2, words: [
const QuranWord(id: 4246, location: '2:4:1', lineNumber: 5, textUthmani: 'وَٱلَّذِينَ', charTypeName: 'word'),
const QuranWord(id: 4247, location: '2:4:2', lineNumber: 5, textUthmani: 'يُؤْمِنُونَ', charTypeName: 'word'),
const QuranWord(id: 4248, location: '2:4:3', lineNumber: 5, textUthmani: 'بِمَآ', charTypeName: 'word'),
const QuranWord(id: 4249, location: '2:4:4', lineNumber: 5, textUthmani: 'أُنزِلَ', charTypeName: 'word'),
const QuranWord(id: 4250, location: '2:4:5', lineNumber: 6, textUthmani: 'إِلَيْكَ', charTypeName: 'word'),
const QuranWord(id: 4251, location: '2:4:6', lineNumber: 6, textUthmani: 'وَمَآ', charTypeName: 'word'),
const QuranWord(id: 4252, location: '2:4:7', lineNumber: 6, textUthmani: 'أُنزِلَ', charTypeName: 'word'),
const QuranWord(id: 4253, location: '2:4:8', lineNumber: 6, textUthmani: 'مِن', charTypeName: 'word'),
const QuranWord(id: 4254, location: '2:4:9', lineNumber: 6, textUthmani: 'قَبْلِكَ', charTypeName: 'word'),
const QuranWord(id: 4255, location: '2:4:10', lineNumber: 6, textUthmani: 'وَبِٱلْـَٔاخِرَةِ', charTypeName: 'word'),
const QuranWord(id: 4256, location: '2:4:11', lineNumber: 6, textUthmani: 'هُمْ', charTypeName: 'word'),
const QuranWord(id: 4257, location: '2:4:12', lineNumber: 6, textUthmani: 'يُوقِنُونَ', charTypeName: 'word'),
const QuranWord(id: 4258, location: '2:4:13', lineNumber: 6, textUthmani: '٤', charTypeName: 'end'),
]),
QuranVerse(id: 12, verseNumber: 5, verseKey: '2:5', juzNumber: 1, pageNumber: 2, words: [
const QuranWord(id: 5544, location: '2:5:1', lineNumber: 7, textUthmani: 'أُو۟لَـٰٓئِكَ', charTypeName: 'word'),
const QuranWord(id: 5545, location: '2:5:2', lineNumber: 7, textUthmani: 'عَلَىٰ', charTypeName: 'word'),
const QuranWord(id: 5546, location: '2:5:3', lineNumber: 7, textUthmani: 'هُدًۭى', charTypeName: 'word'),
const QuranWord(id: 5547, location: '2:5:4', lineNumber: 7, textUthmani: 'مِّن', charTypeName: 'word'),
const QuranWord(id: 5548, location: '2:5:5', lineNumber: 7, textUthmani: 'رَّبِّهِمْ ۖ', charTypeName: 'word'),
const QuranWord(id: 5550, location: '2:5:6', lineNumber: 7, textUthmani: 'وَأُو۟لَـٰٓئِكَ', charTypeName: 'word'),
const QuranWord(id: 5551, location: '2:5:7', lineNumber: 8, textUthmani: 'هُمُ', charTypeName: 'word'),
const QuranWord(id: 5552, location: '2:5:8', lineNumber: 8, textUthmani: 'ٱلْمُفْلِحُونَ', charTypeName: 'word'),
const QuranWord(id: 5553, location: '2:5:9', lineNumber: 8, textUthmani: '٥', charTypeName: 'end'),
]),
    ],
  );

  static final QuranPageData _page4Fallback = QuranPageData(
    pageNumber: 4,
    juzNumber: 1,
    surahNumber: 2,
    surahName: 'Al-Baqarah',
    surahArabicName: 'سُورَةُ البَقَرَةِ',
    isSurahStart: false,
    verses: [
QuranVerse(id: 24, verseNumber: 17, verseKey: '2:17', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 19766, location: '2:17:1', lineNumber: 1, textUthmani: 'مَثَلُهُمْ', charTypeName: 'word'),
const QuranWord(id: 19767, location: '2:17:2', lineNumber: 1, textUthmani: 'كَمَثَلِ', charTypeName: 'word'),
const QuranWord(id: 19768, location: '2:17:3', lineNumber: 1, textUthmani: 'ٱلَّذِى', charTypeName: 'word'),
const QuranWord(id: 19769, location: '2:17:4', lineNumber: 1, textUthmani: 'ٱسْتَوْقَدَ', charTypeName: 'word'),
const QuranWord(id: 19770, location: '2:17:5', lineNumber: 1, textUthmani: 'نَارًۭا', charTypeName: 'word'),
const QuranWord(id: 19771, location: '2:17:6', lineNumber: 1, textUthmani: 'فَلَمَّآ', charTypeName: 'word'),
const QuranWord(id: 19772, location: '2:17:7', lineNumber: 1, textUthmani: 'أَضَآءَتْ', charTypeName: 'word'),
const QuranWord(id: 19773, location: '2:17:8', lineNumber: 1, textUthmani: 'مَا', charTypeName: 'word'),
const QuranWord(id: 19774, location: '2:17:9', lineNumber: 1, textUthmani: 'حَوْلَهُۥ', charTypeName: 'word'),
const QuranWord(id: 19775, location: '2:17:10', lineNumber: 2, textUthmani: 'ذَهَبَ', charTypeName: 'word'),
const QuranWord(id: 19776, location: '2:17:11', lineNumber: 2, textUthmani: 'ٱللَّهُ', charTypeName: 'word'),
const QuranWord(id: 19777, location: '2:17:12', lineNumber: 2, textUthmani: 'بِنُورِهِمْ', charTypeName: 'word'),
const QuranWord(id: 19778, location: '2:17:13', lineNumber: 2, textUthmani: 'وَتَرَكَهُمْ', charTypeName: 'word'),
const QuranWord(id: 19779, location: '2:17:14', lineNumber: 2, textUthmani: 'فِى', charTypeName: 'word'),
const QuranWord(id: 19780, location: '2:17:15', lineNumber: 2, textUthmani: 'ظُلُمَـٰتٍۢ', charTypeName: 'word'),
const QuranWord(id: 19781, location: '2:17:16', lineNumber: 2, textUthmani: 'لَّا', charTypeName: 'word'),
const QuranWord(id: 19782, location: '2:17:17', lineNumber: 2, textUthmani: 'يُبْصِرُونَ', charTypeName: 'word'),
const QuranWord(id: 19783, location: '2:17:18', lineNumber: 2, textUthmani: '١٧', charTypeName: 'end'),
]),
QuranVerse(id: 25, verseNumber: 18, verseKey: '2:18', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 20856, location: '2:18:1', lineNumber: 2, textUthmani: 'صُمٌّۢ', charTypeName: 'word'),
const QuranWord(id: 20857, location: '2:18:2', lineNumber: 3, textUthmani: 'بُكْمٌ', charTypeName: 'word'),
const QuranWord(id: 20858, location: '2:18:3', lineNumber: 3, textUthmani: 'عُمْىٌۭ', charTypeName: 'word'),
const QuranWord(id: 20859, location: '2:18:4', lineNumber: 3, textUthmani: 'فَهُمْ', charTypeName: 'word'),
const QuranWord(id: 20860, location: '2:18:5', lineNumber: 3, textUthmani: 'لَا', charTypeName: 'word'),
const QuranWord(id: 20861, location: '2:18:6', lineNumber: 3, textUthmani: 'يَرْجِعُونَ', charTypeName: 'word'),
const QuranWord(id: 20862, location: '2:18:7', lineNumber: 3, textUthmani: '١٨', charTypeName: 'end'),
]),
QuranVerse(id: 26, verseNumber: 19, verseKey: '2:19', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 22027, location: '2:19:1', lineNumber: 3, textUthmani: 'أَوْ', charTypeName: 'word'),
const QuranWord(id: 22028, location: '2:19:2', lineNumber: 3, textUthmani: 'كَصَيِّبٍۢ', charTypeName: 'word'),
const QuranWord(id: 22029, location: '2:19:3', lineNumber: 3, textUthmani: 'مِّنَ', charTypeName: 'word'),
const QuranWord(id: 22030, location: '2:19:4', lineNumber: 3, textUthmani: 'ٱلسَّمَآءِ', charTypeName: 'word'),
const QuranWord(id: 22031, location: '2:19:5', lineNumber: 3, textUthmani: 'فِيهِ', charTypeName: 'word'),
const QuranWord(id: 22032, location: '2:19:6', lineNumber: 4, textUthmani: 'ظُلُمَـٰتٌۭ', charTypeName: 'word'),
const QuranWord(id: 22033, location: '2:19:7', lineNumber: 4, textUthmani: 'وَرَعْدٌۭ', charTypeName: 'word'),
const QuranWord(id: 22034, location: '2:19:8', lineNumber: 4, textUthmani: 'وَبَرْقٌۭ', charTypeName: 'word'),
const QuranWord(id: 22035, location: '2:19:9', lineNumber: 4, textUthmani: 'يَجْعَلُونَ', charTypeName: 'word'),
const QuranWord(id: 22036, location: '2:19:10', lineNumber: 4, textUthmani: 'أَصَـٰبِعَهُمْ', charTypeName: 'word'),
const QuranWord(id: 22037, location: '2:19:11', lineNumber: 4, textUthmani: 'فِىٓ', charTypeName: 'word'),
const QuranWord(id: 22038, location: '2:19:12', lineNumber: 4, textUthmani: 'ءَاذَانِهِم', charTypeName: 'word'),
const QuranWord(id: 22039, location: '2:19:13', lineNumber: 4, textUthmani: 'مِّنَ', charTypeName: 'word'),
const QuranWord(id: 22040, location: '2:19:14', lineNumber: 4, textUthmani: 'ٱلصَّوَٰعِقِ', charTypeName: 'word'),
const QuranWord(id: 22041, location: '2:19:15', lineNumber: 5, textUthmani: 'حَذَرَ', charTypeName: 'word'),
const QuranWord(id: 22042, location: '2:19:16', lineNumber: 5, textUthmani: 'ٱلْمَوْتِ ۚ', charTypeName: 'word'),
const QuranWord(id: 22044, location: '2:19:17', lineNumber: 5, textUthmani: 'وَٱللَّهُ', charTypeName: 'word'),
const QuranWord(id: 22045, location: '2:19:18', lineNumber: 5, textUthmani: 'مُحِيطٌۢ', charTypeName: 'word'),
const QuranWord(id: 22046, location: '2:19:19', lineNumber: 5, textUthmani: 'بِٱلْكَـٰفِرِينَ', charTypeName: 'word'),
const QuranWord(id: 22047, location: '2:19:20', lineNumber: 5, textUthmani: '١٩', charTypeName: 'end'),
]),
QuranVerse(id: 27, verseNumber: 20, verseKey: '2:20', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 23077, location: '2:20:1', lineNumber: 5, textUthmani: 'يَكَادُ', charTypeName: 'word'),
const QuranWord(id: 23078, location: '2:20:2', lineNumber: 5, textUthmani: 'ٱلْبَرْقُ', charTypeName: 'word'),
const QuranWord(id: 23079, location: '2:20:3', lineNumber: 5, textUthmani: 'يَخْطَفُ', charTypeName: 'word'),
const QuranWord(id: 23080, location: '2:20:4', lineNumber: 6, textUthmani: 'أَبْصَـٰرَهُمْ ۖ', charTypeName: 'word'),
const QuranWord(id: 23082, location: '2:20:5', lineNumber: 6, textUthmani: 'كُلَّمَآ', charTypeName: 'word'),
const QuranWord(id: 23083, location: '2:20:6', lineNumber: 6, textUthmani: 'أَضَآءَ', charTypeName: 'word'),
const QuranWord(id: 23084, location: '2:20:7', lineNumber: 6, textUthmani: 'لَهُم', charTypeName: 'word'),
const QuranWord(id: 23085, location: '2:20:8', lineNumber: 6, textUthmani: 'مَّشَوْا۟', charTypeName: 'word'),
const QuranWord(id: 23086, location: '2:20:9', lineNumber: 6, textUthmani: 'فِيهِ', charTypeName: 'word'),
const QuranWord(id: 23087, location: '2:20:10', lineNumber: 6, textUthmani: 'وَإِذَآ', charTypeName: 'word'),
const QuranWord(id: 23088, location: '2:20:11', lineNumber: 6, textUthmani: 'أَظْلَمَ', charTypeName: 'word'),
const QuranWord(id: 23089, location: '2:20:12', lineNumber: 6, textUthmani: 'عَلَيْهِمْ', charTypeName: 'word'),
const QuranWord(id: 23090, location: '2:20:13', lineNumber: 6, textUthmani: 'قَامُوا۟ ۚ', charTypeName: 'word'),
const QuranWord(id: 23092, location: '2:20:14', lineNumber: 7, textUthmani: 'وَلَوْ', charTypeName: 'word'),
const QuranWord(id: 23093, location: '2:20:15', lineNumber: 7, textUthmani: 'شَآءَ', charTypeName: 'word'),
const QuranWord(id: 23094, location: '2:20:16', lineNumber: 7, textUthmani: 'ٱللَّهُ', charTypeName: 'word'),
const QuranWord(id: 23095, location: '2:20:17', lineNumber: 7, textUthmani: 'لَذَهَبَ', charTypeName: 'word'),
const QuranWord(id: 23096, location: '2:20:18', lineNumber: 7, textUthmani: 'بِسَمْعِهِمْ', charTypeName: 'word'),
const QuranWord(id: 23097, location: '2:20:19', lineNumber: 7, textUthmani: 'وَأَبْصَـٰرِهِمْ ۚ', charTypeName: 'word'),
const QuranWord(id: 23099, location: '2:20:20', lineNumber: 7, textUthmani: 'إِنَّ', charTypeName: 'word'),
const QuranWord(id: 23100, location: '2:20:21', lineNumber: 7, textUthmani: 'ٱللَّهَ', charTypeName: 'word'),
const QuranWord(id: 23101, location: '2:20:22', lineNumber: 7, textUthmani: 'عَلَىٰ', charTypeName: 'word'),
const QuranWord(id: 23102, location: '2:20:23', lineNumber: 7, textUthmani: 'كُلِّ', charTypeName: 'word'),
const QuranWord(id: 23103, location: '2:20:24', lineNumber: 8, textUthmani: 'شَىْءٍۢ', charTypeName: 'word'),
const QuranWord(id: 23104, location: '2:20:25', lineNumber: 8, textUthmani: 'قَدِيرٌۭ', charTypeName: 'word'),
const QuranWord(id: 23105, location: '2:20:26', lineNumber: 8, textUthmani: '٢٠', charTypeName: 'end'),
]),
QuranVerse(id: 28, verseNumber: 21, verseKey: '2:21', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 24292, location: '2:21:1', lineNumber: 8, textUthmani: 'يَـٰٓأَيُّهَا', charTypeName: 'word'),
const QuranWord(id: 24293, location: '2:21:2', lineNumber: 8, textUthmani: 'ٱلنَّاسُ', charTypeName: 'word'),
const QuranWord(id: 24294, location: '2:21:3', lineNumber: 8, textUthmani: 'ٱعْبُدُوا۟', charTypeName: 'word'),
const QuranWord(id: 24295, location: '2:21:4', lineNumber: 8, textUthmani: 'رَبَّكُمُ', charTypeName: 'word'),
const QuranWord(id: 24296, location: '2:21:5', lineNumber: 8, textUthmani: 'ٱلَّذِى', charTypeName: 'word'),
const QuranWord(id: 24297, location: '2:21:6', lineNumber: 8, textUthmani: 'خَلَقَكُمْ', charTypeName: 'word'),
const QuranWord(id: 24298, location: '2:21:7', lineNumber: 9, textUthmani: 'وَٱلَّذِينَ', charTypeName: 'word'),
const QuranWord(id: 24299, location: '2:21:8', lineNumber: 9, textUthmani: 'مِن', charTypeName: 'word'),
const QuranWord(id: 24300, location: '2:21:9', lineNumber: 9, textUthmani: 'قَبْلِكُمْ', charTypeName: 'word'),
const QuranWord(id: 24301, location: '2:21:10', lineNumber: 9, textUthmani: 'لَعَلَّكُمْ', charTypeName: 'word'),
const QuranWord(id: 24302, location: '2:21:11', lineNumber: 9, textUthmani: 'تَتَّقُونَ', charTypeName: 'word'),
const QuranWord(id: 24303, location: '2:21:12', lineNumber: 9, textUthmani: '٢١', charTypeName: 'end'),
]),
QuranVerse(id: 29, verseNumber: 22, verseKey: '2:22', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 25289, location: '2:22:1', lineNumber: 9, textUthmani: 'ٱلَّذِى', charTypeName: 'word'),
const QuranWord(id: 25290, location: '2:22:2', lineNumber: 9, textUthmani: 'جَعَلَ', charTypeName: 'word'),
const QuranWord(id: 25291, location: '2:22:3', lineNumber: 9, textUthmani: 'لَكُمُ', charTypeName: 'word'),
const QuranWord(id: 25292, location: '2:22:4', lineNumber: 10, textUthmani: 'ٱلْأَرْضَ', charTypeName: 'word'),
const QuranWord(id: 25293, location: '2:22:5', lineNumber: 10, textUthmani: 'فِرَٰشًۭا', charTypeName: 'word'),
const QuranWord(id: 25294, location: '2:22:6', lineNumber: 10, textUthmani: 'وَٱلسَّمَآءَ', charTypeName: 'word'),
const QuranWord(id: 25295, location: '2:22:7', lineNumber: 10, textUthmani: 'بِنَآءًۭ', charTypeName: 'word'),
const QuranWord(id: 25296, location: '2:22:8', lineNumber: 10, textUthmani: 'وَأَنزَلَ', charTypeName: 'word'),
const QuranWord(id: 25297, location: '2:22:9', lineNumber: 10, textUthmani: 'مِنَ', charTypeName: 'word'),
const QuranWord(id: 25298, location: '2:22:10', lineNumber: 10, textUthmani: 'ٱلسَّمَآءِ', charTypeName: 'word'),
const QuranWord(id: 25299, location: '2:22:11', lineNumber: 10, textUthmani: 'مَآءًۭ', charTypeName: 'word'),
const QuranWord(id: 25300, location: '2:22:12', lineNumber: 10, textUthmani: 'فَأَخْرَجَ', charTypeName: 'word'),
const QuranWord(id: 25301, location: '2:22:13', lineNumber: 11, textUthmani: 'بِهِۦ', charTypeName: 'word'),
const QuranWord(id: 25302, location: '2:22:14', lineNumber: 11, textUthmani: 'مِنَ', charTypeName: 'word'),
const QuranWord(id: 25303, location: '2:22:15', lineNumber: 11, textUthmani: 'ٱلثَّمَرَٰتِ', charTypeName: 'word'),
const QuranWord(id: 25304, location: '2:22:16', lineNumber: 11, textUthmani: 'رِزْقًۭا', charTypeName: 'word'),
const QuranWord(id: 25305, location: '2:22:17', lineNumber: 11, textUthmani: 'لَّكُمْ ۖ', charTypeName: 'word'),
const QuranWord(id: 25307, location: '2:22:18', lineNumber: 11, textUthmani: 'فَلَا', charTypeName: 'word'),
const QuranWord(id: 25308, location: '2:22:19', lineNumber: 11, textUthmani: 'تَجْعَلُوا۟', charTypeName: 'word'),
const QuranWord(id: 25309, location: '2:22:20', lineNumber: 11, textUthmani: 'لِلَّهِ', charTypeName: 'word'),
const QuranWord(id: 25310, location: '2:22:21', lineNumber: 11, textUthmani: 'أَندَادًۭا', charTypeName: 'word'),
const QuranWord(id: 25311, location: '2:22:22', lineNumber: 11, textUthmani: 'وَأَنتُمْ', charTypeName: 'word'),
const QuranWord(id: 25312, location: '2:22:23', lineNumber: 12, textUthmani: 'تَعْلَمُونَ', charTypeName: 'word'),
const QuranWord(id: 25313, location: '2:22:24', lineNumber: 12, textUthmani: '٢٢', charTypeName: 'end'),
]),
QuranVerse(id: 30, verseNumber: 23, verseKey: '2:23', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 26426, location: '2:23:1', lineNumber: 12, textUthmani: 'وَإِن', charTypeName: 'word'),
const QuranWord(id: 26427, location: '2:23:2', lineNumber: 12, textUthmani: 'كُنتُمْ', charTypeName: 'word'),
const QuranWord(id: 26428, location: '2:23:3', lineNumber: 12, textUthmani: 'فِى', charTypeName: 'word'),
const QuranWord(id: 26429, location: '2:23:4', lineNumber: 12, textUthmani: 'رَيْبٍۢ', charTypeName: 'word'),
const QuranWord(id: 26430, location: '2:23:5', lineNumber: 12, textUthmani: 'مِّمَّا', charTypeName: 'word'),
const QuranWord(id: 26431, location: '2:23:6', lineNumber: 12, textUthmani: 'نَزَّلْنَا', charTypeName: 'word'),
const QuranWord(id: 26432, location: '2:23:7', lineNumber: 12, textUthmani: 'عَلَىٰ', charTypeName: 'word'),
const QuranWord(id: 26433, location: '2:23:8', lineNumber: 12, textUthmani: 'عَبْدِنَا', charTypeName: 'word'),
const QuranWord(id: 26434, location: '2:23:9', lineNumber: 13, textUthmani: 'فَأْتُوا۟', charTypeName: 'word'),
const QuranWord(id: 26435, location: '2:23:10', lineNumber: 13, textUthmani: 'بِسُورَةٍۢ', charTypeName: 'word'),
const QuranWord(id: 26436, location: '2:23:11', lineNumber: 13, textUthmani: 'مِّن', charTypeName: 'word'),
const QuranWord(id: 26437, location: '2:23:12', lineNumber: 13, textUthmani: 'مِّثْلِهِۦ', charTypeName: 'word'),
const QuranWord(id: 26438, location: '2:23:13', lineNumber: 13, textUthmani: 'وَٱدْعُوا۟', charTypeName: 'word'),
const QuranWord(id: 26439, location: '2:23:14', lineNumber: 13, textUthmani: 'شُهَدَآءَكُم', charTypeName: 'word'),
const QuranWord(id: 26440, location: '2:23:15', lineNumber: 13, textUthmani: 'مِّن', charTypeName: 'word'),
const QuranWord(id: 26441, location: '2:23:16', lineNumber: 13, textUthmani: 'دُونِ', charTypeName: 'word'),
const QuranWord(id: 26442, location: '2:23:17', lineNumber: 13, textUthmani: 'ٱللَّهِ', charTypeName: 'word'),
const QuranWord(id: 26443, location: '2:23:18', lineNumber: 14, textUthmani: 'إِن', charTypeName: 'word'),
const QuranWord(id: 26444, location: '2:23:19', lineNumber: 14, textUthmani: 'كُنتُمْ', charTypeName: 'word'),
const QuranWord(id: 26445, location: '2:23:20', lineNumber: 14, textUthmani: 'صَـٰدِقِينَ', charTypeName: 'word'),
const QuranWord(id: 26446, location: '2:23:21', lineNumber: 14, textUthmani: '٢٣', charTypeName: 'end'),
]),
QuranVerse(id: 31, verseNumber: 24, verseKey: '2:24', juzNumber: 1, pageNumber: 4, words: [
const QuranWord(id: 27434, location: '2:24:1', lineNumber: 14, textUthmani: 'فَإِن', charTypeName: 'word'),
const QuranWord(id: 27435, location: '2:24:2', lineNumber: 14, textUthmani: 'لَّمْ', charTypeName: 'word'),
const QuranWord(id: 27436, location: '2:24:3', lineNumber: 14, textUthmani: 'تَفْعَلُوا۟', charTypeName: 'word'),
const QuranWord(id: 27437, location: '2:24:4', lineNumber: 14, textUthmani: 'وَلَن', charTypeName: 'word'),
const QuranWord(id: 27438, location: '2:24:5', lineNumber: 14, textUthmani: 'تَفْعَلُوا۟', charTypeName: 'word'),
const QuranWord(id: 27439, location: '2:24:6', lineNumber: 14, textUthmani: 'فَٱتَّقُوا۟', charTypeName: 'word'),
const QuranWord(id: 27440, location: '2:24:7', lineNumber: 15, textUthmani: 'ٱلنَّارَ', charTypeName: 'word'),
const QuranWord(id: 27441, location: '2:24:8', lineNumber: 15, textUthmani: 'ٱلَّتِى', charTypeName: 'word'),
const QuranWord(id: 27442, location: '2:24:9', lineNumber: 15, textUthmani: 'وَقُودُهَا', charTypeName: 'word'),
const QuranWord(id: 27443, location: '2:24:10', lineNumber: 15, textUthmani: 'ٱلنَّاسُ', charTypeName: 'word'),
const QuranWord(id: 27444, location: '2:24:11', lineNumber: 15, textUthmani: 'وَٱلْحِجَارَةُ ۖ', charTypeName: 'word'),
const QuranWord(id: 27446, location: '2:24:12', lineNumber: 15, textUthmani: 'أُعِدَّتْ', charTypeName: 'word'),
const QuranWord(id: 27447, location: '2:24:13', lineNumber: 15, textUthmani: 'لِلْكَـٰفِرِينَ', charTypeName: 'word'),
const QuranWord(id: 27448, location: '2:24:14', lineNumber: 15, textUthmani: '٢٤', charTypeName: 'end'),
]),
    ],
  );
}
