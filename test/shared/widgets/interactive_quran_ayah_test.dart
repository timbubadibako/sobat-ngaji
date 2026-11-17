import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/shared/widgets/interactive_quran_ayah.dart';

void main() {
  testWidgets('InteractiveQuranAyah renders words and end-of-ayah marker', (tester) async {
    final words = [
      const QuranWordItem(text: 'بِسْمِ', status: QuranWordStatus.approved),
      const QuranWordItem(text: 'اللّٰهِ', status: QuranWordStatus.normal),
      const QuranWordItem(text: 'الرَّحْمٰنِ', status: QuranWordStatus.tajweedWarn),
      const QuranWordItem(text: 'الرَّحِيْمِ', status: QuranWordStatus.makhrajError),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InteractiveQuranAyah(
            words: words,
            ayahNumber: 1,
          ),
        ),
      ),
    );

    // Verify Arabic text rendering within the Text.rich widget
    final textFinder = find.byType(RichText);
    expect(textFinder, findsOneWidget);

    final richText = tester.widget<RichText>(textFinder);
    final textSpan = richText.text as TextSpan;

    // Verify word contents and end of ayah \u06DD ornament with Arabic numeral ۱
    final fullText = textSpan.toPlainText();
    expect(fullText.contains('بِسْمِ'), isTrue);
    expect(fullText.contains('اللّٰهِ'), isTrue);
    expect(fullText.contains('الرَّحْمٰنِ'), isTrue);
    expect(fullText.contains('الرَّحِيْمِ'), isTrue);
    expect(fullText.contains('\u06DD'), isTrue);
    expect(fullText.contains('\u0661'), isTrue);
  });

  testWidgets('InteractiveQuranAyah triggers onWordTap callback', (tester) async {
    QuranWordItem? tappedWord;

    final words = [
      const QuranWordItem(text: 'اَلْحَمْدُ', status: QuranWordStatus.makhrajError),
      const QuranWordItem(text: 'لِلّٰهِ', status: QuranWordStatus.approved),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InteractiveQuranAyah(
            words: words,
            ayahNumber: 2,
            onWordTap: (word) {
              tappedWord = word;
            },
          ),
        ),
      ),
    );

    // Tap on the RichText area
    await tester.tap(find.byType(RichText));
    await tester.pumpAndSettle();

    // Verify widget builds without exceptions and handles layout properly
    expect(find.byType(InteractiveQuranAyah), findsOneWidget);
    expect(tappedWord, isNotNull);
    expect(['اَلْحَمْدُ', 'لِلّٰهِ'].contains(tappedWord?.text), isTrue);
  });
}
