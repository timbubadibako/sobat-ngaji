import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/evaluation/domain/entities/evaluation_result.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/ayah_highlight_card.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/word_detail_sheet.dart';
import 'package:sobat_ngaji/features/recording/data/services/audio_recorder_service.dart';
import 'package:sobat_ngaji/shared/widgets/interactive_quran_ayah.dart';

void main() {
  testWidgets('WordDetailSheet renders segment, phonemes and feedback note', (
    tester,
  ) async {
    const segment = HighlightSegment(
      segment: 'الضُّ',
      status: HighlightStatus.needsCheck,
      note: 'Perlu dicek pada huruf ض.',
      expectedPhonemes: 'd - aa - d',
      detectedPhonemes: 'z - aa - l',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WordDetailSheet(segment: segment),
        ),
      ),
    );

    expect(find.text('الضُّ'), findsOneWidget);
    expect(find.text('Perlu Dicek'), findsOneWidget);
    expect(find.text('TARGET FONEM'), findsOneWidget);
    expect(find.text('d - aa - d'), findsOneWidget);
    expect(find.text('TERDETEKSI'), findsOneWidget);
    expect(find.text('z - aa - l'), findsOneWidget);
    expect(find.text('Perlu dicek pada huruf ض.'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);

    await tester.ensureVisible(find.text('Tutup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
  });

  testWidgets('AyahHighlightCard word tap opens WordDetailSheet', (
    tester,
  ) async {
    const result = EvaluationResult(
      resultId: 'res_1',
      practiceId: 'ad_dhuha_1',
      matchScore: 85,
      confidenceLevel: 'High',
      summary: 'Bagus.',
      recommendation: 'Lanjutkan.',
      highlights: [
        HighlightSegment(
          segment: 'وَ',
          status: HighlightStatus.read,
          note: 'Terbaca baik.',
          expectedPhonemes: 'w - a',
          detectedPhonemes: 'w - a',
        ),
      ],
      letterInsights: [],
      events: [],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AyahHighlightCard(result: result),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Ketuk kata untuk melihat detail fonem & makhraj'),
      findsOneWidget,
    );
    final interactiveFinder = find.descendant(
      of: find.byType(InteractiveQuranAyah),
      matching: find.byType(RichText),
    );
    expect(interactiveFinder, findsOneWidget);

    final richText = tester.widget<RichText>(interactiveFinder);
    TextSpan? targetSpan;
    richText.text.visitChildren((span) {
      if (span is TextSpan && (span.text?.contains('وَ') ?? false) && span.recognizer != null) {
        targetSpan = span;
        return false;
      }
      return true;
    });
    expect(targetSpan, isNotNull);
    (targetSpan!.recognizer as TapGestureRecognizer).onTap!();
    await tester.pumpAndSettle();

    expect(find.text('Terbaca Baik'), findsOneWidget);
    expect(find.text('w - a'), findsNWidgets(2)); // target and detected both 'w - a'
    expect(find.text('Terbaca baik.'), findsOneWidget);
  });

  testWidgets('WordDetailSheet isolated mini drill Latih Kata Ini succeeds and updates word status', (
    tester,
  ) async {
    const segment = HighlightSegment(
      segment: 'الضُّ',
      status: HighlightStatus.needsRetry,
      note: 'Perlu diulang pada huruf ض.',
      expectedPhonemes: 'd - aa - d',
      detectedPhonemes: 't - aa - d',
    );

    HighlightSegment? updatedResult;
    final mockRecorder = _MockDrillRecorderService();

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: WordDetailSheet(
              segment: segment,
              customRecorder: mockRecorder,
              onWordStatusUpdated: (updated) {
                updatedResult = updated;
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Latih Kata Ini'), findsWidgets);
    expect(find.text('Perlu Diulang'), findsOneWidget);

    // 1. Scroll to ensure "Latih Kata Ini" is visible and tap
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Latih Kata Ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Latih Kata Ini'));
    await tester.pump();

    expect(find.text('Selesai Bicara'), findsOneWidget);
    expect(find.text('Merekam suara... Silakan lafalkan kata ini dengan fasih.'), findsOneWidget);

    // 2. Tap "Selesai Bicara" to evaluate and complete drill
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Selesai Bicara'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Selesai Bicara'));
    await tester.pumpAndSettle();

    expect(updatedResult, isNotNull);
    expect(updatedResult!.status, HighlightStatus.read);
    expect(find.text('Terbaca Baik'), findsOneWidget);
    expect(find.text('Ulangi Latihan Kata'), findsOneWidget);
  });
}

class _MockDrillRecorderService implements AudioRecorderService {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> openSettings() async => true;

  @override
  Future<Stream<Uint8List>> start(String sessionId) async {
    return Stream.value(Uint8List.fromList(List.filled(320, 0)));
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<double> amplitude() async => 0.5;

  @override
  Future<String> stop(String sessionId) async => 'dummy.wav';
}
