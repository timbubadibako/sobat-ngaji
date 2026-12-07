import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/mushaf/domain/entities/quran_page_model.dart';
import 'package:sobat_ngaji/features/mushaf/presentation/widgets/surah_flow_view.dart';

void main() {
  testWidgets('SurahFlowView renders surah hero, bismillah, and verse cards', (tester) async {
    final mockVerse = QuranVerse(
      id: 1,
      verseNumber: 1,
      verseKey: '36:1',
      juzNumber: 22,
      pageNumber: 440,
      words: const [
        QuranWord(
          id: 1,
          location: '36:1:1',
          lineNumber: 1,
          textUthmani: 'يسٓ',
          charTypeName: 'word',
          textUthmaniTajweed: '<rule class=madda_obligatory>يسٓ</rule>',
        ),
      ],
    );

    final mockPageData = QuranPageData(
      pageNumber: 440,
      juzNumber: 22,
      surahNumber: 36,
      surahName: 'Ya-Sin',
      surahArabicName: 'يس',
      isSurahStart: true,
      verses: [mockVerse],
    );

    QuranWord? tappedWord;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SurahFlowView(
            pageData: mockPageData,
            wordColorOverrides: const {},
            isTajweedAuto: true,
            selectedWord: null,
            onWordTap: (word) => tappedWord = word,
          ),
        ),
      ),
    );

    expect(find.text('MODE ALIR AYAT (MODEL YASIN)'), findsOneWidget);
    expect(find.text('Ya-Sin'), findsOneWidget);
    expect(find.text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'), findsOneWidget);
    expect(find.text('DAFTAR AYAT MENGALIR'), findsOneWidget);
    expect(find.text('١'), findsOneWidget); // Nomor ayat Arab di octagon

    // Tap kartu ayat untuk membuka action sheet
    await tester.tap(find.text('يسٓ'));
    await tester.pumpAndSettle();

    expect(find.text('Latih Ayat'), findsOneWidget);
    expect(find.text('Dengarkan'), findsOneWidget);
  });
}
