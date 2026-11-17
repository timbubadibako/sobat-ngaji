import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/evaluation/presentation/widgets/audio_comparison_player.dart';
import 'package:sobat_ngaji/features/practice/data/services/reference_audio_service.dart';
import 'package:sobat_ngaji/features/practice/domain/entities/practice_item.dart';
import 'package:sobat_ngaji/features/practice/presentation/controllers/practice_controller.dart';

void main() {
  testWidgets('AudioComparisonPlayer renders Qari reference and toggles playback', (
    tester,
  ) async {
    const item = PracticeItem(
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

    final mockAudioService = MockReferenceAudioService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceItemProvider('ad_dhuha_1').overrideWith(
            (ref) async => item,
          ),
          referenceAudioServiceProvider.overrideWithValue(mockAudioService),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AudioComparisonPlayer(practiceId: 'ad_dhuha_1'),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Pembanding Audio Qari'), findsOneWidget);
    expect(find.text('Syaikh Mahmud Khalil Al-Husary'), findsOneWidget);
    expect(find.text('Ad-Dhuha · Ayat 1'), findsOneWidget);
    expect(find.text('Dengarkan Referensi'), findsOneWidget);

    await tester.tap(find.text('Dengarkan Referensi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Jeda Referensi'), findsOneWidget);
    expect(find.text('Memutar'), findsOneWidget);
  });
}
