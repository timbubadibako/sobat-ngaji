import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/mushaf/data/repositories/quran_page_repository.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/page_reading_state.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/quran_page_model.dart';
import 'package:sobat_ngaji/features/mushaf/domain/services/tajweed_colorizer.dart';
import 'package:sobat_ngaji/features/mushaf/presentation/controllers/mushaf_page_controller.dart';
import 'package:sobat_ngaji/features/mushaf/presentation/controllers/page_reading_controller.dart';
import 'package:sobat_ngaji/features/recording/data/services/audio_recorder_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QuranPageRepository', () {
    test('loads bundled fallback for page 4 (Al-Baqarah 17-24)', () async {
      final repo = QuranPageRepository();
      final pageData = await repo.getPage(4);

      expect(pageData.pageNumber, 4);
      expect(pageData.surahNumber, 2);
      expect(pageData.surahName, 'Al-Baqarah');
      expect(pageData.verses.length, greaterThanOrEqualTo(5));
      expect(pageData.verses.first.verseKey, '2:17');
    });

    test('loads bundled fallback for page 2 (Al-Baqarah 1-5)', () async {
      final repo = QuranPageRepository();
      final pageData = await repo.getPage(2);

      expect(pageData.pageNumber, 2);
      expect(pageData.isSurahStart, isTrue);
      expect(pageData.verses.first.verseKey, '2:1');
      expect(pageData.verses.first.words.first.textUthmani, anyOf(equals('الۤمۤ'), equals('الٓمٓ')));
    });
  });

  group('TajweedColorizer', () {
    test('detects maddah wave as mad rule', () {
      final rule = TajweedColorizer.detectRule('فَلَمَّآ');
      expect(rule, TajweedRule.mad);
    });

    test('detects ghunnah with shaddah on meem/nun', () {
      final rule = TajweedColorizer.detectRule('مِّن');
      expect(rule, TajweedRule.ghunnah);
    });

    test('detects iqlab with small meem', () {
      final rule = TajweedColorizer.detectRule('صُمٌّۢ');
      expect(rule, TajweedRule.iqlab);
    });
  });

  group('MushafPageController', () {
    test('updates word color override and ayah color override', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(mushafPageControllerProvider.notifier);

      // Wait for initial load
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // 1. Set word color
      controller.setWordColor('2:17:1', Colors.red);
      expect(controller.state.wordColorOverrides['2:17:1'], Colors.red);

      // 2. Set sentence / ayah color
      final verse = QuranVerse(
        id: 24,
        verseNumber: 17,
        verseKey: '2:17',
        juzNumber: 1,
        pageNumber: 4,
        words: [
          const QuranWord(id: 310, location: '2:17:1', lineNumber: 1, textUthmani: 'مَثَلُهُمْ', charTypeName: 'word'),
          const QuranWord(id: 311, location: '2:17:2', lineNumber: 1, textUthmani: 'كَمَثَلِ', charTypeName: 'word'),
        ],
      );
      controller.setAyahColor(verse, Colors.green);
      expect(controller.state.wordColorOverrides['2:17:1'], Colors.green);
      expect(controller.state.wordColorOverrides['2:17:2'], Colors.green);

      // 3. Clear colors
      controller.clearAllColors();
      expect(controller.state.wordColorOverrides.isEmpty, isTrue);
    });
  });

  group('PageReadingController', () {
    test('starts live reading in minimal feedback mode and completes with summary score', () async {
      final container = ProviderContainer(
        overrides: [
          audioRecorderServiceProvider.overrideWithValue(const MockAudioRecorderService()),
        ],
      );
      addTearDown(container.dispose);
      final repo = QuranPageRepository();
      final pageData = await repo.getPage(4);
      final controller = container.read(pageReadingControllerProvider.notifier);

      expect(controller.state.status, PageReadingStatus.idle);

      // Start reading
      await controller.startReading(pageData);
      expect(controller.state.status, PageReadingStatus.active);
      expect(controller.state.isMinimalFeedback, isTrue);
      expect(controller.state.totalWords, greaterThan(0));

      // Stop reading
      await controller.stopReading();
      expect(controller.state.status, PageReadingStatus.completed);
      expect(controller.state.fluencyScore, inInclusiveRange(0.0, 100.0));

      // Reset
      controller.resetReading();
      expect(controller.state.status, PageReadingStatus.idle);
    });
  });
}
