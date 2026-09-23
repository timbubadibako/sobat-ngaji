import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_evaluation_service.dart';

void main() {
  test('matches Python evaluation golden fixtures', () async {
    final fixtures = jsonDecode(
      await File('test/fixtures/local_asr/evaluation_goldens.json').readAsString(),
    ) as List<dynamic>;
    final evaluator = LocalEvaluationService();

    for (final raw in fixtures) {
      final fixture = raw as Map<String, dynamic>;
      expect(
        evaluator.evaluate(fixture['target'] as String, fixture['prediction'] as String),
        fixture['expected'],
        reason: fixture['name'] as String,
      );
    }
  });

  test('marks spoken words and leaves future words pending', () {
    final segments = LocalEvaluationService().alignPartial(
      targetPhoneme: 'بِسمِ للَااهِ',
      arabicText: 'بِسْمِ اللّٰهِ',
      prediction: 'بِسمِ',
    );

    expect(segments.map((segment) => segment['status']), [
      'correct',
      'pending',
    ]);
  });

  test('marks inaccurate completed words as uncertain or incorrect', () {
    final segments = LocalEvaluationService().alignPartial(
      targetPhoneme: 'بِسمِ للَااهِ',
      arabicText: 'بِسْمِ اللّٰهِ',
      prediction: 'تَسمِ للَااهِ',
      finalResult: true,
    );

    expect(segments.first['status'], isNot('correct'));
    expect(segments.last['status'], 'correct');
  });
}
