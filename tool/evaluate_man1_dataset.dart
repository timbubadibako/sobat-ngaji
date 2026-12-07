import 'dart:io';

import 'package:sobat_ngaji/features/local_asr/data/local_evaluation_service.dart';
import 'package:sobat_ngaji/features/local_asr/domain/entities/weighted_levenshtein_config.dart';

/// Testbed evaluasi batch dataset santri/siswa MAN 1 Kuningan.
/// Membandingkan prediksi fonemik ASR dengan ground truth referensi dan penilaian guru BTQ.
void main(List<String> arguments) async {
  stdout.writeln('================================================================');
  stdout.writeln(' TESTBED EVALUASI ILMIAH TILAWAH: MAN 1 KUNINGAN (SKRIPSI FKOM) ');
  stdout.writeln('================================================================');

  final localEval = LocalEvaluationService();

  // Dataset sampel pengujian representatif siswa MAN 1 Kuningan
  // Mencakup ragam kesalahan makhraj mutajanisain, mutaqaribain, dan durasi mad
  final testCases = [
    {
      'id': 'MAN1_001',
      'student': 'Siswa A (Kelas X-A)',
      'verse': 'Ad-Dhuha: 1',
      'arabic': 'وَالضُّحَىٰ',
      'target_phoneme': 'waddaa haa',
      'asr_prediction': 'waddaa haa',
      'teacher_verdict': 'Lulus (Makhraj dan mad tepat)',
      'expected_status': 'passed',
    },
    {
      'id': 'MAN1_002',
      'student': 'Siswa B (Kelas X-B)',
      'verse': 'Ad-Dhuha: 1',
      'arabic': 'وَالضُّحَىٰ',
      'target_phoneme': 'waddaa haa',
      'asr_prediction': 'wazzaa lha', // Dad tertukar Zhal, Mad drop
      'teacher_verdict': 'Perlu Cek (ض tertukar ظ, mad kurang 1 harakat)',
      'expected_status': 'tajweedWarn',
    },
    {
      'id': 'MAN1_003',
      'student': 'Siswa C (Kelas XI-Agama)',
      'verse': 'Al-Ikhlas: 1',
      'arabic': 'قُلْ هُوَ اللّٰهُ أَحَدٌ',
      'target_phoneme': 'qul huwa llaahu ahad',
      'asr_prediction': 'kul huwa llaahu ahad', // Qaf tertukar Kaf (mutaqaribain)
      'teacher_verdict': 'Salah Makhraj (Qaf dibaca Kaf)',
      'expected_status': 'tajweedWarn',
    },
    {
      'id': 'MAN1_004',
      'student': 'Siswa D (Kelas X-C)',
      'verse': 'Al-Fatihah: 1',
      'arabic': 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ',
      'target_phoneme': 'bismi llaahir rahmaanir rahiim',
      'asr_prediction': 'bismi llahir rahmanir rahim', // Semua mad pendek
      'teacher_verdict': 'Peringatan Tajwid (Mad thabi\'i terlewat)',
      'expected_status': 'tajweedWarn',
    },
    {
      'id': 'MAN1_005',
      'student': 'Siswa E (Kelas XII-IPA)',
      'verse': 'Al-Falaq: 1',
      'arabic': 'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
      'target_phoneme': 'qul a\'uuzu birabbil falaq',
      'asr_prediction': 'kul a\'uudu birabbil falak', // Qaf->Kaf, Dzal->Dal, Qaf->Kaf
      'teacher_verdict': 'Salah Makhraj Ganda',
      'expected_status': 'makhrajError',
    },
  ];

  stdout.writeln('| ID | Siswa | Ayat | Target | Deteksi ASR | Skor (%) | PER | Status AI | Catatan Guru BTQ |');
  stdout.writeln('|:---|:---|:---|:---|:---|:---:|:---:|:---:|:---|');

  var totalSimilarity = 0.0;
  var totalPer = 0.0;
  var matchAgreementCount = 0;

  for (final item in testCases) {
    final target = item['target_phoneme']!;
    final hyp = item['asr_prediction']!;

    final eval = localEval.evaluateWeighted(
      target,
      hyp,
      level: RecitationLevel.intermediate,
    );

    final sim = (eval['similarity'] as num).toDouble();
    final ops = eval['operations'] as List<dynamic>;
    final errCount = ops.where((op) => op['type'] != 'equal').length;
    final refLen = target.replaceAll(' ', '').length;
    final per = refLen > 0 ? (errCount / refLen).clamp(0.0, 1.0) : 0.0;

    // Evaluasi kata per kata menggunakan alignPartial (karena penilai tilawah menguji per kata)
    final wordSegments = localEval.alignPartial(
      targetPhoneme: target,
      arabicText: item['arabic']!,
      prediction: hyp,
      finalResult: true,
      level: RecitationLevel.intermediate,
    );

    // Ambil status keseluruhan dari status terburuk per kata
    var calculatedStatus = 'passed';
    if (wordSegments.any((w) => w['status'] == 'incorrect')) {
      calculatedStatus = wordSegments.where((w) => w['status'] == 'incorrect').length > 1
          ? 'makhrajError'
          : 'tajweedWarn';
    } else if (wordSegments.any((w) => w['status'] == 'uncertain')) {
      calculatedStatus = 'tajweedWarn';
    }

    final status = calculatedStatus;

    totalSimilarity += sim;
    totalPer += per;

    if (status == item['expected_status']) {
      matchAgreementCount++;
    }

    stdout.writeln(
      '| ${item['id']} | ${item['student']} | ${item['verse']} | `$target` | `$hyp` | '
      '${sim.toStringAsFixed(1)}% | ${per.toStringAsFixed(2)} | **$status** | ${item['teacher_verdict']} |',
    );
  }

  stdout.writeln('----------------------------------------------------------------');
  stdout.writeln('Rangkuman Uji Evaluasi:');
  stdout.writeln('- Rata-rata Skor Kemiripan Weighted Levenshtein: ${(totalSimilarity / testCases.length).toStringAsFixed(2)}%');
  stdout.writeln('- Rata-rata Phoneme Error Rate (PER): ${(totalPer / testCases.length).toStringAsFixed(3)}');
  stdout.writeln('- Keselarasan AI dengan Vonis Guru BTQ: $matchAgreementCount/${testCases.length} (${(matchAgreementCount / testCases.length * 100).toStringAsFixed(1)}%)');
  stdout.writeln('================================================================');
}
