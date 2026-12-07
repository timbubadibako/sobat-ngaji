import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_evaluation_service.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_phoneme_map.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/page_reading_state.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/quran_page_model.dart';
import 'package:sobat_ngaji/features/mushaf/presentation/controllers/page_reading_controller.dart';
import 'package:sobat_ngaji/features/recording/data/services/audio_recorder_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PageRecitationSession ASR & Alignment Audit Tests', () {
    late LocalEvaluationService evaluationService;

    setUp(() {
      evaluationService = LocalEvaluationService();
    });

    test('1. Suara ngasal "aaaaa" tidak boleh match dengan target Quran fonem', () {
      const targetArabic = 'إِنَّ ٱلَّذِينَ كَفَرُوا۟';
      const targetPhoneme = 'inna llaðiina kafaruu';
      const gibberishPrediction = 'aaaaa';

      final segments = evaluationService.alignPartial(
        targetPhoneme: targetPhoneme,
        arabicText: targetArabic,
        prediction: gibberishPrediction,
        finalResult: false,
      );

      // Kata target tidak boleh ada yang correct (harus pending atau tidak match)
      final correctSegments = segments.where((s) => s['status'] == 'correct').toList();
      expect(correctSegments, isEmpty, reason: 'Suara ngasal "aaaa" tidak boleh bernilai correct / hijau');
    });

    test('2. Pembacaan mengalir (Wasal) mencocokkan kata berurutan dengan benar', () {
      const targetArabic = 'إِنَّ ٱلَّذِينَ كَفَرُوا۟';
      const targetPhoneme = 'inna llaðiina kafaruu';

      // Tahap 1: Pembaca baru melafalkan "inna"
      final step1 = evaluationService.alignPartial(
        targetPhoneme: targetPhoneme,
        arabicText: targetArabic,
        prediction: 'inna',
      );
      expect(step1[0]['status'], 'correct', reason: 'Kata pertama "inna" harus correct');
      expect(step1[1]['status'], 'pending', reason: 'Kata kedua masih pending');
      expect(step1[2]['status'], 'pending', reason: 'Kata ketiga masih pending');

      // Tahap 2: Pembaca lanjut wasal tanpa jeda "inna llaðiina"
      final step2 = evaluationService.alignPartial(
        targetPhoneme: targetPhoneme,
        arabicText: targetArabic,
        prediction: 'inna llaðiina',
      );
      expect(step2[0]['status'], 'correct');
      expect(step2[1]['status'], 'correct', reason: 'Kata kedua "alladziina" harus correct');
      expect(step2[2]['status'], 'pending');

      // Tahap 3: Pembaca menyelesaikan kalimat "inna llaðiina kafaruu"
      final step3 = evaluationService.alignPartial(
        targetPhoneme: targetPhoneme,
        arabicText: targetArabic,
        prediction: 'inna llaðiina kafaruu',
      );
      expect(step3[0]['status'], 'correct');
      expect(step3[1]['status'], 'correct');
      expect(step3[2]['status'], 'correct', reason: 'Seluruh kata terucap benar secara mengalir');
    });

    test('3. Kesalahan makhraj terdeteksi (uncertain/incorrect) bukan passed', () {
      const targetArabic = 'ٱلْحَمْدُ لِلَّهِ';
      const targetPhoneme = 'alhamdu lillaahi';
      // Kesalahan makhraj: 'ha' diganti 'kho' (alkhomdu)
      const mispronounced = 'alxomdu lillaahi';

      final segments = evaluationService.alignPartial(
        targetPhoneme: targetPhoneme,
        arabicText: targetArabic,
        prediction: mispronounced,
      );

      // Kata pertama tidak boleh 100% correct
      expect(segments[0]['status'], isNot('correct'), reason: 'Makhraj salah harus mendapat warning/incorrect');
    });

    test('4. Integrasi Controller: Pengucapan ngasal ditolak & pengucapan benar memajukan kursor', () async {
      final mockPhonemeMap = LocalPhonemeMap({
        'بِسْمِ': 'bismi',
        'ٱللَّهِ': 'lillaahi',
        'ٱلرَّحْمَٰنِ': 'rrahmaani',
        'ٱلرَّحِيمِ': 'rrahiim',
      });

      final container = ProviderContainer(
        overrides: [
          audioRecorderServiceProvider.overrideWithValue(MockAudioRecorderService()),
          localPhonemeMapProvider.overrideWith((ref) async => mockPhonemeMap),
        ],
      );

      final controller = container.read(pageReadingControllerProvider.notifier);

      final dummyPage = QuranPageData(
        pageNumber: 1,
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        surahArabicName: 'الفاتحة',
        juzNumber: 1,
        isSurahStart: true,
        verses: [
          QuranVerse(
            id: 1,
            verseNumber: 1,
            verseKey: '1:1',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 1, location: '1:1:1', lineNumber: 1, textUthmani: 'بِسْمِ', charTypeName: 'word'),
              QuranWord(id: 2, location: '1:1:2', lineNumber: 1, textUthmani: 'ٱللَّهِ', charTypeName: 'word'),
              QuranWord(id: 3, location: '1:1:3', lineNumber: 1, textUthmani: 'ٱلرَّحْمَٰنِ', charTypeName: 'word'),
              QuranWord(id: 4, location: '1:1:4', lineNumber: 1, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
            ],
          ),
        ],
      );

      await controller.startReading(dummyPage);
      final initialState = container.read(pageReadingControllerProvider);
      expect(initialState.currentWordLocation, '1:1:1');
      expect(initialState.wordsPassed, 0);

      // A. Simulasi input ngasal "wooooo aaaaa"
      controller.applyAcousticPrediction('woooo aaaaa');
      final stateAfterGibberish = container.read(pageReadingControllerProvider);

      // Kursor harus tetap berada di kata pertama dan 0 kata lolos
      expect(stateAfterGibberish.currentWordLocation, '1:1:1');
      expect(stateAfterGibberish.wordsPassed, 0, reason: 'Tidak boleh ada kata lolos saat input ngasal');

      // B. Sekarang simulasi input benar "bismi"
      controller.applyAcousticPrediction('bismi');
      final stateAfterCorrect = container.read(pageReadingControllerProvider);

      // Kata pertama lolos dan kursor maju ke kata kedua
      expect(stateAfterCorrect.wordEvaluations['1:1:1'], WordFeedbackStatus.passed);
      expect(stateAfterCorrect.wordsPassed, 1);
      expect(stateAfterCorrect.currentWordLocation, '1:1:2', reason: 'Kursor maju ke kata 2 setelah kata 1 benar');

      // C. Lanjut membaca kata berikutnya dalam wasal: "bismi lillaahi"
      controller.applyAcousticPrediction('bismi lillaahi');
      final stateAfterSecond = container.read(pageReadingControllerProvider);
      expect(stateAfterSecond.wordEvaluations['1:1:2'], WordFeedbackStatus.passed);
      expect(stateAfterSecond.wordsPassed, 2);
      expect(stateAfterSecond.currentWordLocation, '1:1:3');

      container.dispose();
    });

    test('5. Detail alignPartial behavior pada satu ayat', () {
      const targetArabic = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
      const targetPhoneme = 'bismi lillaahi rrahmaani rrahiim';

      // Kasus A: User baru ngomong 'bismi'
      final partial1 = evaluationService.alignPartial(
        targetPhoneme: targetPhoneme,
        arabicText: targetArabic,
        prediction: 'bismi',
        finalResult: false,
      );
      expect(partial1[0]['status'], 'correct');
      expect(partial1[1]['status'], 'pending');

      // Kasus B: User ngomong ngasal 'aaaaa'
      final gibberish = evaluationService.alignPartial(
        targetPhoneme: targetPhoneme,
        arabicText: targetArabic,
        prediction: 'aaaaa',
        finalResult: false,
      );
      // Cek apakah ada kata yang correct saat ngomong ngasal
      final correctWords = gibberish.where((w) => w['status'] == 'correct').toList();
      expect(correctWords, isEmpty);
    });

    test('6. Diagnosa kesalahan kata (kuning & merah) mencatat WordEvaluationDetail komparasi fonem & talaqqi note', () async {
      final mockPhonemeMap = LocalPhonemeMap({
        'ٱلْحَمْدُ': 'alhamdu',
        'لِلَّهِ': 'lillaahi',
        'رَبِّ': 'rabbi',
        'ٱلْعَٰلَمِينَ': 'l3aalamiin',
      });

      final container = ProviderContainer(
        overrides: [
          audioRecorderServiceProvider.overrideWithValue(MockAudioRecorderService()),
          localPhonemeMapProvider.overrideWith((ref) async => mockPhonemeMap),
        ],
      );

      final controller = container.read(pageReadingControllerProvider.notifier);

      final page = QuranPageData(
        pageNumber: 1,
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        surahArabicName: 'الفاتحة',
        juzNumber: 1,
        isSurahStart: true,
        verses: [
          QuranVerse(
            id: 2,
            verseNumber: 2,
            verseKey: '1:2',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 1, location: '1:2:1', lineNumber: 2, textUthmani: 'ٱلْحَمْدُ', charTypeName: 'word'),
              QuranWord(id: 2, location: '1:2:2', lineNumber: 2, textUthmani: 'لِلَّهِ', charTypeName: 'word'),
              QuranWord(id: 3, location: '1:2:3', lineNumber: 2, textUthmani: 'رَبِّ', charTypeName: 'word'),
              QuranWord(id: 4, location: '1:2:4', lineNumber: 2, textUthmani: 'ٱلْعَٰلَمِينَ', charTypeName: 'word'),
            ],
          ),
        ],
      );

      await controller.startReading(page);

      // Simulasi pelafalan dengan kesalahan tajwid/makhraj pada kata pertama ("alxomdu" bukannya "alhamdu")
      // dan kata kedua benar ("lillaahi")
      controller.applyAcousticPrediction('alxomdu lillaahi');

      final state = container.read(pageReadingControllerProvider);

      // Kata pertama tidak boleh passed, harus tajweedWarn atau makhrajError
      final firstEval = state.wordEvaluations['1:2:1'];
      expect(firstEval, isNotNull);
      expect(firstEval != WordFeedbackStatus.passed, isTrue, reason: 'Kata yang salah makhraj tidak boleh passed');

      // Detail diagnostik kata pertama harus tersimpan di wordDetails
      final firstDetail = state.wordDetails['1:2:1'];
      expect(firstDetail, isNotNull);
      expect(firstDetail!.targetPhonemes, contains('alhamdu'));
      expect(firstDetail.detectedPhonemes, contains('alxo'));
      expect(firstDetail.note, isNotEmpty);

      // Kata kedua benar harus passed
      expect(state.wordEvaluations['1:2:2'], WordFeedbackStatus.passed);

      // Kursor harus maju melewati kata 1 dan 2 ke kata 3 ('1:2:3')
      expect(state.currentWordLocation, '1:2:3');

      container.dispose();
    });

    test('7. Pembacaan multi-ayat selesai & status completed mempertahankan warna evaluasi untuk inspeksi', () async {
      final mockPhonemeMap = LocalPhonemeMap({
        'بِسْمِ': 'bismi',
        'ٱللَّهِ': 'lillaahi',
        'ٱلْحَمْدُ': 'alhamdu',
        'لِلَّهِ': 'lillaahi',
      });

      final container = ProviderContainer(
        overrides: [
          audioRecorderServiceProvider.overrideWithValue(MockAudioRecorderService()),
          localPhonemeMapProvider.overrideWith((ref) async => mockPhonemeMap),
        ],
      );

      final controller = container.read(pageReadingControllerProvider.notifier);

      final page = QuranPageData(
        pageNumber: 1,
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        surahArabicName: 'الفاتحة',
        juzNumber: 1,
        isSurahStart: true,
        verses: [
          QuranVerse(
            id: 1,
            verseNumber: 1,
            verseKey: '1:1',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 1, location: '1:1:1', lineNumber: 1, textUthmani: 'بِسْمِ', charTypeName: 'word'),
              QuranWord(id: 2, location: '1:1:2', lineNumber: 1, textUthmani: 'ٱللَّهِ', charTypeName: 'word'),
            ],
          ),
          QuranVerse(
            id: 2,
            verseNumber: 2,
            verseKey: '1:2',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 3, location: '1:2:1', lineNumber: 2, textUthmani: 'ٱلْحَمْدُ', charTypeName: 'word'),
              QuranWord(id: 4, location: '1:2:2', lineNumber: 2, textUthmani: 'لِلَّهِ', charTypeName: 'word'),
            ],
          ),
        ],
      );

      await controller.startReading(page);

      // Baca Ayat 1 dulu
      controller.applyAcousticPrediction('bismi lillaahi');
      // Lalu lanjut baca Ayat 2 secara kontinu
      controller.applyAcousticPrediction('bismi lillaahi alhamdu lillaahi');

      final state = container.read(pageReadingControllerProvider);

      // Semua kata harus terwarnai dan sesi berstatus completed
      expect(state.status, PageReadingStatus.completed);
      expect(state.wordEvaluations['1:1:1'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:1:2'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:2:1'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:2:2'], WordFeedbackStatus.passed);

      container.dispose();
    });

    test('8. Al-Fatihah Ayat 1 ke Ayat 2 & 3: Aliran kontinu kumulatif tidak boleh loncat', () async {
      final mockPhonemeMap = LocalPhonemeMap({
        // Ayat 1: بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ
        'بِسْمِ': 'بِسمِ',
        'ٱللَّهِ': 'للَااهِ',
        'ٱلرَّحْمَـٰنِ': 'ررَحمَاانِ',
        'ٱلرَّحِيمِ': 'ررَحِۦۦم',
        // Ayat 2: الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ
        'ٱلْحَمْدُ': 'ءَلحَمدُ',
        'لِلَّهِ': 'لِللَااهِ',
        'رَبِّ': 'رَببُ',
        'ٱلْعَـٰلَمِينَ': 'لعَاالَمِۦۦن',
        // Ayat 3: الرَّحْمَنِ الرَّحِيمِ (kata kembar dengan ayat 1)
        'الرَّحْمَـٰنِ': 'ررَحمَاانِ',
        'الرَّحِيمِ': 'ررَحِۦۦم',
      });

      final container = ProviderContainer(
        overrides: [
          audioRecorderServiceProvider.overrideWithValue(MockAudioRecorderService()),
          localPhonemeMapProvider.overrideWith((ref) async => mockPhonemeMap),
        ],
      );

      final controller = container.read(pageReadingControllerProvider.notifier);

      final fatihahPage = QuranPageData(
        pageNumber: 1,
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        surahArabicName: 'الفاتحة',
        juzNumber: 1,
        isSurahStart: true,
        verses: [
          QuranVerse(
            id: 1,
            verseNumber: 1,
            verseKey: '1:1',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 1, location: '1:1:1', lineNumber: 1, textUthmani: 'بِسْمِ', charTypeName: 'word'),
              QuranWord(id: 2, location: '1:1:2', lineNumber: 1, textUthmani: 'ٱللَّهِ', charTypeName: 'word'),
              QuranWord(id: 3, location: '1:1:3', lineNumber: 1, textUthmani: 'ٱلرَّحْمَـٰنِ', charTypeName: 'word'),
              QuranWord(id: 4, location: '1:1:4', lineNumber: 1, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
            ],
          ),
          QuranVerse(
            id: 2,
            verseNumber: 2,
            verseKey: '1:2',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 5, location: '1:2:1', lineNumber: 2, textUthmani: 'ٱلْحَمْدُ', charTypeName: 'word'),
              QuranWord(id: 6, location: '1:2:2', lineNumber: 2, textUthmani: 'لِلَّهِ', charTypeName: 'word'),
              QuranWord(id: 7, location: '1:2:3', lineNumber: 2, textUthmani: 'رَبِّ', charTypeName: 'word'),
              QuranWord(id: 8, location: '1:2:4', lineNumber: 2, textUthmani: 'ٱلْعَـٰلَمِينَ', charTypeName: 'word'),
            ],
          ),
          QuranVerse(
            id: 3,
            verseNumber: 3,
            verseKey: '1:3',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 9, location: '1:3:1', lineNumber: 3, textUthmani: 'ٱلرَّحْمَـٰنِ', charTypeName: 'word'),
              QuranWord(id: 10, location: '1:3:2', lineNumber: 3, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
            ],
          ),
        ],
      );

      await controller.startReading(fatihahPage);

      // 1. Santri membaca Ayat 1 secara bertahap
      controller.applyAcousticPrediction('بِسمِ');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:1:2');

      controller.applyAcousticPrediction('بِسمِ للَااهِ');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:1:3');

      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:1:4');

      // Santri menyelesaikan ayat 1
      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم');

      // Kursor WAJIB berada di awal Ayat 2 ('1:2:1' ٱلْحَمْدُ) - TIDAK BOLEH LONCAT KE AYAT 3 ATAU 4!
      var state = container.read(pageReadingControllerProvider);
      expect(state.currentWordLocation, '1:2:1', reason: 'Setelah ayat 1 selesai, kursor wajib di 1:2:1 (Alhamdu)');
      expect(state.wordEvaluations['1:1:1'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:1:2'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:1:3'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:1:4'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:2:1'], isNull);
      expect(state.wordEvaluations['1:3:1'], isNull, reason: 'Ayat 3 tidak boleh dievaluasi saat baru selesai ayat 1');

      // 2. Simulasi buffer ASR masih menampung ayat 1 sebelum santri bersuara di ayat 2
      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:2:1');

      // 3. Santri mulai membaca Ayat 2 ("Alhamdu lillaahi")
      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم ءَلحَمدُ');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:2:2');
      expect(container.read(pageReadingControllerProvider).wordEvaluations['1:2:1'], WordFeedbackStatus.passed);

      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم ءَلحَمدُ لِللَااهِ');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:2:3');
      expect(container.read(pageReadingControllerProvider).wordEvaluations['1:2:2'], WordFeedbackStatus.passed);

      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم ءَلحَمدُ لِللَااهِ رَببُ');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:2:4');
      expect(container.read(pageReadingControllerProvider).wordEvaluations['1:2:3'], WordFeedbackStatus.passed);

      // Kata ke-4 ayat 2 dengan dagger alif (Al-Aalamiin)
      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم ءَلحَمدُ لِللَااهِ رَببُ لعَاالَمِۦۦن');

      // Kursor WAJIB berpindah ke awal Ayat 3 ('1:3:1')
      state = container.read(pageReadingControllerProvider);
      expect(state.currentWordLocation, '1:3:1', reason: 'Setelah ayat 2 selesai, kursor wajib di 1:3:1 (Ar-Rahman ayat 3)');
      expect(state.wordEvaluations['1:2:4'], WordFeedbackStatus.passed);

      // 4. Santri membaca Ayat 3 ("Ar-Rahmaan Ar-Rahiim")
      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم ءَلحَمدُ لِللَااهِ رَببُ لعَاالَمِۦۦن ررَحمَاانِ');
      expect(container.read(pageReadingControllerProvider).currentWordLocation, '1:3:2');

      controller.applyAcousticPrediction('بِسمِ للَااهِ ررَحمَاانِ ررَحِۦۦم ءَلحَمدُ لِللَااهِ رَببُ لعَاالَمِۦۦن ررَحمَاانِ ررَحِۦۦم');

      // Seluruh 3 ayat selesai
      state = container.read(pageReadingControllerProvider);
      expect(state.wordEvaluations['1:3:1'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:3:2'], WordFeedbackStatus.passed);
      expect(state.status, PageReadingStatus.completed);

      container.dispose();
    });

    test('9. Auto-Trim Opening Noise / Stutter: Noise sebelum pembacaan awal tidak memblokir evaluasi kata pertama', () async {
      final mockPhonemeMap = LocalPhonemeMap({
        'بِسْمِ': 'بِسمِ',
        'ٱللَّهِ': 'للَااهِ',
        'ٱلرَّحْمَـٰنِ': 'ررَحمَاانِ',
        'ٱلرَّحِيمِ': 'ررَحِۦۦم',
      });

      final container = ProviderContainer(
        overrides: [
          audioRecorderServiceProvider.overrideWithValue(MockAudioRecorderService()),
          localPhonemeMapProvider.overrideWith((ref) async => mockPhonemeMap),
        ],
      );

      final controller = container.read(pageReadingControllerProvider.notifier);
      final fatihah1 = QuranPageData(
        pageNumber: 1,
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        surahArabicName: 'الفاتحة',
        juzNumber: 1,
        isSurahStart: true,
        verses: [
          QuranVerse(
            id: 1,
            verseNumber: 1,
            verseKey: '1:1',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 1, location: '1:1:1', lineNumber: 1, textUthmani: 'بِسْمِ', charTypeName: 'word'),
              QuranWord(id: 2, location: '1:1:2', lineNumber: 1, textUthmani: 'ٱللَّهِ', charTypeName: 'word'),
              QuranWord(id: 3, location: '1:1:3', lineNumber: 1, textUthmani: 'ٱلرَّحْمَـٰنِ', charTypeName: 'word'),
              QuranWord(id: 4, location: '1:1:4', lineNumber: 1, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
            ],
          ),
        ],
      );

      await controller.startReading(fatihah1);

      // Simulasi logcat nyata: mikrofon menangkap 20 karakter noise sebelum santri membaca bismillah
      // "لَاايُحمَاانِررَحِۦۦمبِمِللَااهِ"
      controller.applyAcousticPrediction('لَاايُحمَاانِررَحِۦۦمبِمِللَااهِ');

      final state = container.read(pageReadingControllerProvider);
      // Evaluasi harus memotong noise "لَاايُحمَاانِررَحِۦۦم" dan mengevaluasi "بِمِ" (word 1) & "للَااهِ" (word 2)
      expect(state.wordEvaluations['1:1:1'], WordFeedbackStatus.passed, reason: 'Kata pertama harus passed meskipun didahului noise');
      expect(state.wordEvaluations['1:1:2'], WordFeedbackStatus.passed, reason: 'Kata kedua harus passed mengikuti kata pertama');
      expect(state.currentWordLocation, '1:1:3');

      container.dispose();
    });

    test('10. Automation Test Riil Logcat HP: Wasal Al-Fatihah Ayat 1 s/d 5 tanpa terpotong & anti-stuck di Ayat 3', () async {
      final mockPhonemeMap = LocalPhonemeMap({
        'بِسْمِ': 'بِسمِ',
        'ٱللَّهِ': 'للَااهِ',
        'ٱلرَّحْمَـٰنِ': 'ررَحمَاانِ',
        'ٱلرَّحِيمِ': 'ررَحِۦۦم',
        'ٱلْحَمْدُ': 'ءَلحَمدُ',
        'لِلَّهِ': 'لِللَااهِ',
        'رَبِّ': 'رَببُ',
        'ٱلْعَـٰلَمِينَ': 'لعَاالَمِۦۦن',
        'مَـٰلِكِ': 'ماالِكِ',
        'يَوْمِ': 'يَومِ',
        'ٱلدِّينِ': 'ددِۦۦن',
        'إِيَّاكَ': 'ءِييَااكَ',
        'نَعْبُدُ': 'نَعبُدُ',
        'وَإِيَّاكَ': 'وَءِييَااكَ',
        'نَسْتَعِينُ': 'نَستَعِۦۦن',
      });

      final container = ProviderContainer(
        overrides: [
          audioRecorderServiceProvider.overrideWithValue(MockAudioRecorderService()),
          localPhonemeMapProvider.overrideWith((ref) async => mockPhonemeMap),
        ],
      );

      final controller = container.read(pageReadingControllerProvider.notifier);

      final fatihah5Ayahs = QuranPageData(
        pageNumber: 1,
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        surahArabicName: 'الفاتحة',
        juzNumber: 1,
        isSurahStart: true,
        verses: [
          // Ayat 1
          QuranVerse(
            id: 1,
            verseNumber: 1,
            verseKey: '1:1',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 1, location: '1:1:1', lineNumber: 1, textUthmani: 'بِسْمِ', charTypeName: 'word'),
              QuranWord(id: 2, location: '1:1:2', lineNumber: 1, textUthmani: 'ٱللَّهِ', charTypeName: 'word'),
              QuranWord(id: 3, location: '1:1:3', lineNumber: 1, textUthmani: 'ٱلرَّحْمَـٰنِ', charTypeName: 'word'),
              QuranWord(id: 4, location: '1:1:4', lineNumber: 1, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
            ],
          ),
          // Ayat 2
          QuranVerse(
            id: 2,
            verseNumber: 2,
            verseKey: '1:2',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 5, location: '1:2:1', lineNumber: 2, textUthmani: 'ٱلْحَمْدُ', charTypeName: 'word'),
              QuranWord(id: 6, location: '1:2:2', lineNumber: 2, textUthmani: 'لِلَّهِ', charTypeName: 'word'),
              QuranWord(id: 7, location: '1:2:3', lineNumber: 2, textUthmani: 'رَبِّ', charTypeName: 'word'),
              QuranWord(id: 8, location: '1:2:4', lineNumber: 2, textUthmani: 'ٱلْعَـٰلَمِينَ', charTypeName: 'word'),
            ],
          ),
          // Ayat 3
          QuranVerse(
            id: 3,
            verseNumber: 3,
            verseKey: '1:3',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 9, location: '1:3:1', lineNumber: 3, textUthmani: 'ٱلرَّحْمَـٰنِ', charTypeName: 'word'),
              QuranWord(id: 10, location: '1:3:2', lineNumber: 3, textUthmani: 'ٱلرَّحِيمِ', charTypeName: 'word'),
            ],
          ),
          // Ayat 4
          QuranVerse(
            id: 4,
            verseNumber: 4,
            verseKey: '1:4',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 11, location: '1:4:1', lineNumber: 4, textUthmani: 'مَـٰلِكِ', charTypeName: 'word'),
              QuranWord(id: 12, location: '1:4:2', lineNumber: 4, textUthmani: 'يَوْمِ', charTypeName: 'word'),
              QuranWord(id: 13, location: '1:4:3', lineNumber: 4, textUthmani: 'ٱلدِّينِ', charTypeName: 'word'),
            ],
          ),
          // Ayat 5
          QuranVerse(
            id: 5,
            verseNumber: 5,
            verseKey: '1:5',
            juzNumber: 1,
            pageNumber: 1,
            words: [
              QuranWord(id: 14, location: '1:5:1', lineNumber: 5, textUthmani: 'إِيَّاكَ', charTypeName: 'word'),
              QuranWord(id: 15, location: '1:5:2', lineNumber: 5, textUthmani: 'نَعْبُدُ', charTypeName: 'word'),
              QuranWord(id: 16, location: '1:5:3', lineNumber: 5, textUthmani: 'وَإِيَّاكَ', charTypeName: 'word'),
              QuranWord(id: 17, location: '1:5:4', lineNumber: 5, textUthmani: 'نَسْتَعِينُ', charTypeName: 'word'),
            ],
          ),
        ],
      );

      await controller.startReading(fatihah5Ayahs);

      // STEP 1: Simulasi persis logcat 14:15:10 - 14:15:15 (Ayat 1 tuntas)
      controller.applyAcousticPrediction('سمِللَااهِ');
      controller.applyAcousticPrediction('سمِللَااهِررَحمَاانِ');
      controller.applyAcousticPrediction('سمِللَااهِررَحمَاانِررَحِۦۦ');
      // Transisi Ayat 1 ke Ayat 2 saat pembacaan menyambung:
      // Di logcat: "سمِللَااهِررَحمَاانِررَحِۦۦحَلحَمللُلِ" (Alhamdu lillaahi sudah mulai masuk!)
      controller.applyAcousticPrediction('سمِللَااهِررَحمَاانِررَحِۦۦحَلحَمللُلِ');

      // Kursor harus di Ayat 2
      var state = container.read(pageReadingControllerProvider);
      expect(state.currentWordLocation?.startsWith('1:2:'), isTrue,
          reason: 'Setelah Ayat 1 tuntas, kursor harus maju ke Ayat 2');

      // STEP 2: Pembacaan Ayat 2 berlanjut (Alhamdu lillahi rabbil aalamin)
      controller.applyAcousticPrediction('سمِللَااهِررَحمَاانِررَحِۦۦحَلحَمللُلِللَااهِرَببِلعَاامَمِۦۦن');
      state = container.read(pageReadingControllerProvider);
      expect(state.wordEvaluations['1:2:4'], isNotNull,
          reason: 'Ayat 2 kata terakhir wajib ter-evaluasi');

      // STEP 3: Masuk ke Ayat 3 (Ar-Rahmani R-Rahim) persis logcat:
      // Di logcat: "حمَاانِحِۦۦ" (huruf mim di ujung belum selesai, tapi santri langsung lanjut ke Ayat 4!)
      controller.applyAcousticPrediction('سمِللَااهِررَحمَاانِررَحِۦۦحَلحَمللُلِللَااهِرَببِلعَاامَمِۦۦنحمَاانِحِۦۦ');

      // STEP 4: Santri langsung membaca Ayat 4 & 5 persis logcat nyata:
      // "ذَاالِكِيَوددِۦۦنسِييَااكَنَعبُدُوَءِييَااكَنَستَعِۦۦ"
      // Sistem TIDAK BOLEH MACET DI AYAT 3! Harus mengenali Ayat 4 dan maju!
      controller.applyAcousticPrediction(
          'سمِللَااهِررَحمَاانِررَحِۦۦحَلحَمللُلِللَااهِرَببِلعَاامَمِۦۦنحمَاانِحِۦۦذَاالِكِيَوددِۦۦن');

      state = container.read(pageReadingControllerProvider);
      expect(state.currentWordLocation?.startsWith('1:3:'), isFalse,
          reason: 'TIDAK BOLEH TERJEBAK DI AYAT 3 saat santri sudah membaca Ayat 4');
      expect(state.wordEvaluations['1:4:1'], isNotNull,
          reason: 'Ayat 4 kata 1 wajib mulai dievaluasi');

      // STEP 5: Santri membaca Ayat 5 (Iyyaaka na'budu wa iyyaaka nasta'iin)
      controller.applyAcousticPrediction(
          'سمِللَااهِررَحمَاانِررَحِۦۦحَلحَمللُلِللَااهِرَببِلعَاامَمِۦۦنحمَاانِحِۦۦذَاالِكِيَوددِۦۦنسِييَااكَنَعبُدُوَءِييَااكَنَستَعِۦۦ');

      state = container.read(pageReadingControllerProvider);
      expect(state.wordEvaluations['1:5:1'], isNotNull,
          reason: 'Ayat 5 kata 1 wajib mulai dievaluasi');

      container.dispose();
    });
  });
}
