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

      // Baca seluruh 4 kata dari 2 ayat
      controller.applyAcousticPrediction('bismi lillaahi alhamdu lillaahi');

      final state = container.read(pageReadingControllerProvider);

      // Semua kata harus terwarnai dan sesi berstatus completed
      expect(state.status, PageReadingStatus.completed);
      expect(state.wordEvaluations['1:1:1'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:1:2'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:2:1'], WordFeedbackStatus.passed);
      expect(state.wordEvaluations['1:2:2'], WordFeedbackStatus.passed);
      expect(state.wordsPassed, 4);

      // Evaluasi dan diagnostik tetap tersimpan (tidak terhapus) untuk diinspeksi pengguna
      expect(state.wordDetails.length, 4);

      container.dispose();
    });
  });
}
