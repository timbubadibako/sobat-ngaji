import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/evaluation/domain/entities/evaluation_result.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/research_metrics_card.dart';

void main() {
  testWidgets('ResearchMetricsCard toggles and displays scientific metrics', (
    tester,
  ) async {
    const result = EvaluationResult(
      resultId: 'res_1',
      practiceId: 'ad_dhuha_1',
      matchScore: 82,
      confidenceLevel: 'Medium',
      summary: 'Stabil.',
      recommendation: 'Coba ulangi.',
      per: 0.12,
      editDistance: 2,
      latencyMs: 142,
      highlights: [],
      letterInsights: [],
      events: [],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ResearchMetricsCard(result: result),
          ),
        ),
      ),
    );

    expect(
      find.text('Mode Riset & Metrik Ilmiah (Sidang Skripsi)'),
      findsOneWidget,
    );
    expect(
      find.text('Ketuk untuk melihat PER, Levenshtein DP & latensi'),
      findsOneWidget,
    );
    // Initially collapsed:
    expect(find.text('Zipformer CTC INT8 · Zero-LM'), findsNothing);

    // Tap to expand
    await tester.tap(find.text('Mode Riset & Metrik Ilmiah (Sidang Skripsi)'));
    await tester.pumpAndSettle();

    expect(find.text('Zipformer CTC INT8 · Zero-LM'), findsOneWidget);
    expect(find.text('12.0%'), findsOneWidget);
    expect(find.text('2 op'), findsOneWidget);
    expect(find.text('142 ms'), findsOneWidget);
    expect(find.text('Phoneme Error Rate'), findsOneWidget);
    expect(find.text('DP Edit Distance'), findsOneWidget);
    expect(find.text('Latensi Inferensi'), findsOneWidget);

    // Tap to collapse
    await tester.tap(find.text('Mode Riset & Metrik Ilmiah (Sidang Skripsi)'));
    await tester.pumpAndSettle();

    expect(find.text('Zipformer CTC INT8 · Zero-LM'), findsNothing);
  });
}
