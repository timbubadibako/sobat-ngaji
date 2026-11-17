import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/evaluation/domain/entities/evaluation_result.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/controllers/evaluation_controller.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/screens/evaluation_result_screen.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/ai_summary_card.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/audio_comparison_player.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/ayah_highlight_card.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/research_metrics_card.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/score_card.dart';
import 'package:sobat_ngaji/features/practice/data/services/reference_audio_service.dart';
import 'package:sobat_ngaji/features/practice/domain/entities/practice_item.dart';
import 'package:sobat_ngaji/features/practice/presentation/controllers/practice_controller.dart';

void main() {
  testWidgets('EvaluationResultScreen renders full UX layout with research & comparison audio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    const result = EvaluationResult(
      resultId: 'result_1',
      practiceId: 'ad_dhuha_1',
      matchScore: 88,
      confidenceLevel: 'High',
      summary: 'Bacaan stabil dan akurat.',
      recommendation: 'Lanjutkan ke ayat berikutnya.',
      per: 0.10,
      editDistance: 1,
      latencyMs: 135,
      highlights: [
        HighlightSegment(
          segment: 'وَالضُّحَىٰ',
          status: HighlightStatus.read,
          note: 'Makhraj tepat.',
          expectedPhonemes: 'w - a - d - aa - d',
          detectedPhonemes: 'w - a - d - aa - d',
        ),
      ],
      letterInsights: [
        LetterInsight(letter: 'ض', masteryScore: 85, mistakeCount: 0),
      ],
      events: ['evaluation.completed'],
    );

    const practiceItem = PracticeItem(
      id: 'ad_dhuha_1',
      surahName: 'Ad-Dhuha',
      surahNumber: 93,
      ayahLabel: 'Ayat 1',
      arabicName: 'الضحى',
      arabicText: 'وَالضُّحَىٰ',
      translation: 'Demi waktu duha',
      focus: 'Huruf ض',
      level: 'Beginner',
      estimatedMinutes: 3,
      referenceAudioUrl: 'https://example.com/audio/al_husary_93_1.mp3',
      isDaily: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          evaluationResultProvider('result_1').overrideWith(
            (ref) async => result,
          ),
          practiceItemProvider('ad_dhuha_1').overrideWith(
            (ref) async => practiceItem,
          ),
          nextPracticeItemProvider('ad_dhuha_1').overrideWith(
            (ref) async => null,
          ),
          referenceAudioServiceProvider.overrideWithValue(
            MockReferenceAudioService(),
          ),
        ],
        child: const MaterialApp(
          home: EvaluationResultScreen(resultId: 'result_1'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Evaluasi Bacaan'), findsOneWidget);
    expect(find.byType(ScoreCard), findsOneWidget);
    expect(find.byType(AyahHighlightCard), findsOneWidget);
    expect(find.byType(AudioComparisonPlayer), findsOneWidget);
    expect(find.byType(AiSummaryCard), findsOneWidget);
    expect(find.byType(ResearchMetricsCard), findsOneWidget);

    expect(find.text('Pembanding Audio Qari'), findsOneWidget);
    expect(
      find.text('Mode Riset & Metrik Ilmiah (Sidang Skripsi)'),
      findsOneWidget,
    );
  });
}
