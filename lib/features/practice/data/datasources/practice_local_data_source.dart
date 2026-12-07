import 'package:dio/dio.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/practice_item.dart';

/// Local practice catalog used while backend practice API is unavailable.
abstract interface class PracticeLocalDataSource {
  Future<List<PracticeItem>> fetchPracticeItems();

  Future<PracticeItem> fetchPracticeItem(String id);

  Future<Set<String>> fetchCompletedPracticeIds();
}

/// FastAPI-backed practice catalog data source.
class BackendPracticeDataSource implements PracticeLocalDataSource {
  const BackendPracticeDataSource(this._client);

  final Dio _client;

  @override
  Future<List<PracticeItem>> fetchPracticeItems() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/practice-items',
        queryParameters: const {'limit': 100},
      );
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      return items
          .whereType<Map<String, dynamic>>()
          .map(_practiceItemFromJson)
          .toList();
    } on Object catch (error) {
      throw mapDioFailure(
        error,
        fallbackCode: 'practice_load_failed',
        fallbackMessage: 'Materi latihan belum berhasil dimuat.',
      );
    }
  }

  @override
  Future<PracticeItem> fetchPracticeItem(String id) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/practice-items/$id',
      );
      final item = response.data?['item'] as Map<String, dynamic>? ?? const {};
      return _practiceItemFromJson(item);
    } on Object catch (error) {
      throw mapDioFailure(
        error,
        fallbackCode: 'practice_not_found',
        fallbackMessage: 'Materi latihan belum ditemukan.',
      );
    }
  }

  @override
  Future<Set<String>> fetchCompletedPracticeIds() async {
    return const <String>{};
  }

  PracticeItem _practiceItemFromJson(Map<String, dynamic> json) {
    final tags = json['tags'] as List<dynamic>? ?? const [];
    final segments = json['segments'] as List<dynamic>? ?? const [];

    return PracticeItem(
      id: json['id'] as String? ?? '',
      surahName: json['surahName'] as String? ?? '',
      surahNumber: json['surahNumber'] as int? ?? 0,
      ayahLabel: json['ayahLabel'] as String? ?? '',
      arabicName: json['arabicName'] as String? ?? '',
      arabicText: json['arabicText'] as String? ?? '',
      translation: json['translation'] as String? ?? '',
      focus: json['focus'] as String? ?? '',
      level: _displayLevel(json['level'] as String?),
      estimatedMinutes: json['estimatedMinutes'] as int? ?? 5,
      referenceAudioUrl: json['referenceAudioUrl'] as String? ?? '',
      isDaily: json['isDaily'] as bool? ?? false,
      latinHint: json['latinHint'] as String?,
      tags: tags.whereType<String>().toList(),
      ayahNumberStart: json['ayahNumberStart'] as int?,
      ayahNumberEnd: json['ayahNumberEnd'] as int?,
      segments: segments.whereType<Map<String, dynamic>>().map((segment) {
        return PracticeSegment(
          index: segment['index'] as int? ?? 0,
          text: segment['text'] as String? ?? '',
          startChar: segment['startChar'] as int? ?? 0,
          endChar: segment['endChar'] as int? ?? 0,
        );
      }).toList(),
    );
  }

  String _displayLevel(String? level) {
    if (level == null || level.isEmpty) return 'Beginner';
    return '${level[0].toUpperCase()}${level.substring(1)}';
  }
}

/// Static curated practice material for Sprint 3.
class MockPracticeLocalDataSource implements PracticeLocalDataSource {
  const MockPracticeLocalDataSource();

  @override
  Future<List<PracticeItem>> fetchPracticeItems() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));

    // [SUP BAB III - Tabel 3.1] 6 Potongan Frasa Korpus Uji Final Juz 30 (5 Surah MAN 1 Kuningan)
    // Dipadukan dengan ID kompatibilitas unit test (`ad_dhuha_1`, `al_fatihah_1`, `al_ikhlas_1`, `an_nas_1_2`).
    return const [
      PracticeItem(
        id: 'ad_dhuha_1',
        surahName: 'Adh-Dhuha',
        surahNumber: 93,
        ayahLabel: 'Ayat 1–2',
        arabicName: 'الضحى',
        arabicText: 'وَٱلضُّحَىٰ ۝ وَٱلَّيْلِ إِذَا سَجَىٰ',
        translation: 'Demi waktu duha, dan demi malam apabila telah sunyi.',
        focus: 'Dhad–Dal (ض), Ha & Jim, Mad Thabi\'i 3x',
        level: 'Beginner',
        estimatedMinutes: 5,
        referenceAudioUrl: 'mock://audio/ad-dhuha-1',
        isDaily: true,
        tags: ['sup_corpus', 'juz30', 'makhraj', 'mad'],
      ),
      PracticeItem(
        id: 'an_nas_1_2',
        surahName: 'An-Nas',
        surahNumber: 114,
        ayahLabel: 'Ayat 1',
        arabicName: 'الناس',
        arabicText: 'قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ',
        translation: 'Katakanlah, aku berlindung kepada Tuhan manusia.',
        focus: '\'Ain–Hamzah (أَعُوذُ), Ghunnah (نَّ), Mad Thabi\'i',
        level: 'Beginner',
        estimatedMinutes: 4,
        referenceAudioUrl: 'mock://audio/an-nas-1',
        isDaily: false,
        tags: ['sup_corpus', 'juz30', 'makhraj', 'ghunnah'],
      ),
      PracticeItem(
        id: 'sup_an_nas_4',
        surahName: 'An-Nas',
        surahNumber: 114,
        ayahLabel: 'Ayat 4',
        arabicName: 'الناس',
        arabicText: 'مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ',
        translation: 'Dari kejahatan (bisikan) setan yang bersembunyi.',
        focus: 'Syin–Sin (ش–س), Ghunnah (نَّ), Mad Thabi\'i',
        level: 'Beginner',
        estimatedMinutes: 4,
        referenceAudioUrl: 'mock://audio/an-nas-4',
        isDaily: false,
        tags: ['sup_corpus', 'juz30', 'makhraj', 'ghunnah'],
      ),
      PracticeItem(
        id: 'sup_al_fil_1_4',
        surahName: 'Al-Fil',
        surahNumber: 105,
        ayahLabel: 'Ayat 1 & 4',
        arabicName: 'الفيل',
        arabicText: 'أَلَمْ تَرَ كَيْفَ فَعَلَ رَبُّكَ ۝ تَرْمِيهِم بِحِجَارَةٍ مِّن سِجِّيلٍ',
        translation: 'Tidakkah engkau perhatikan bagaimana Tuhanmu bertindak; melempari mereka dengan batu tanah liat.',
        focus: 'Jim–Za (ج), Tha–Ta (ت), Mad Thabi\'i & Kalibrasi Tempo d1 (فَعَلَ)',
        level: 'Intermediate',
        estimatedMinutes: 5,
        referenceAudioUrl: 'mock://audio/al-fil-1-4',
        isDaily: false,
        tags: ['sup_corpus', 'juz30', 'makhraj', 'tempo_baseline'],
      ),
      PracticeItem(
        id: 'sup_al_humazah_1_4',
        surahName: 'Al-Humazah',
        surahNumber: 104,
        ayahLabel: 'Ayat 1 & 4',
        arabicName: 'الهمزة',
        arabicText: 'وَيْلٌ لِّكُلِّ هُمَزَةٍ لُّمَزَةٍ ۝ كَلَّا لَيُنۢبَذَنَّ فِى ٱلْحُطَمَةِ',
        translation: 'Celakalah setiap pengumpat dan pencela; sekali-kali tidak! Pasti ia dilemparkan ke dalam Hutamah.',
        focus: 'Jim–Za (ز), Tha–Ta (ط), Ha (ح–هـ), Ghunnah & Mad Thabi\'i',
        level: 'Intermediate',
        estimatedMinutes: 5,
        referenceAudioUrl: 'mock://audio/al-humazah-1-4',
        isDaily: false,
        tags: ['sup_corpus', 'juz30', 'makhraj', 'ghunnah'],
      ),
      PracticeItem(
        id: 'al_ikhlas_1',
        surahName: 'Al-Ikhlas',
        surahNumber: 112,
        ayahLabel: 'Ayat 1–3',
        arabicName: 'الإخلاص',
        arabicText: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ ۝ ٱللَّهُ ٱلصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ',
        translation: 'Katakanlah, Dialah Allah Yang Maha Esa, tempat bergantung, tidak beranak dan tidak diperanakkan.',
        focus: 'Dhad–Dal (د), Ha (ح–هـ), Mad Thabi\'i (يُو)',
        level: 'Beginner',
        estimatedMinutes: 4,
        referenceAudioUrl: 'mock://audio/al-ikhlas-1-3',
        isDaily: false,
        tags: ['sup_corpus', 'juz30', 'makhraj', 'mad'],
      ),
      PracticeItem(
        id: 'al_fatihah_1',
        surahName: 'Al-Fatihah',
        surahNumber: 1,
        ayahLabel: 'Frasa 1 dari 3',
        arabicName: 'الفاتحة',
        arabicText: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ',
        translation: 'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
        focus: 'Mad dan tempo',
        level: 'Beginner',
        estimatedMinutes: 4,
        referenceAudioUrl: 'mock://audio/al-fatihah-1',
        isDaily: false,
      ),
    ];
  }

  @override
  Future<PracticeItem> fetchPracticeItem(String id) async {
    final items = await fetchPracticeItems();
    return findPracticeItemOrThrow(items, id);
  }

  @override
  Future<Set<String>> fetchCompletedPracticeIds() async {
    return const <String>{};
  }
}

PracticeItem findPracticeItemOrThrow(List<PracticeItem> items, String id) {
  for (final item in items) {
    if (item.id == id) {
      return item;
    }
  }

  throw const AppFailure(
    code: 'practice_not_found',
    message: 'Materi latihan belum ditemukan.',
  );
}
