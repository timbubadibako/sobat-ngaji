# Interactive Kemenag Quran Renderer & Word-Level Evaluation Highlights Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengganti tampilan visualisasi ayat bertumpuk (Wrap box) dengan perender mushaf standar Kemenag (`Text.rich` RTL justified) yang memiliki penandaan status warna per kata (Hijau, Kuning, Merah) secara interaktif pada layar Rekaman, Evaluasi, dan Mushaf.

**Architecture:** Membangun komponen reusable `InteractiveQuranAyah` di `lib/shared/widgets/` menggunakan `Text.rich` + `TextSpan` dengan HarfBuzz RTL text shaping untuk mempertahankan keutuhan kaligrafi huruf sambung Arab. Komponen diintegrasikan ke `AyahHighlightCard` (layar rekaman/evaluasi) dan `MushafScreen` (layar membaca Al-Qur'an), dengan bottom sheet penjelas saat kata diketuk.

**Tech Stack:** Flutter 3+, Dart 3.12+, Riverpod, GoRouter, Material 3.

---

## File Structure & Responsibilities

- **Create:** `lib/shared/widgets/interactive_quran_ayah.dart`
  - Model `QuranWordItem` dan enum `QuranWordStatus`.
  - Widget `InteractiveQuranAyah` (Text.rich, TextSpan, RTL, font fallback, ornamen nomor ayat `\u06DD`).
- **Modify:** `lib/features/evaluation/presentation/widgets/ayah_highlight_card.dart`
  - Ganti `Wrap` widget dengan `InteractiveQuranAyah`.
  - Hubungkan tap callback ke `WordDetailSheet.show()`.
- **Modify:** `lib/features/mushaf/presentation/screens/mushaf_screen.dart`
  - Tampilkan ayat Al-Fatihah 1-7 menggunakan `InteractiveQuranAyah`.
  - Berikan feedback tap kata untuk edukasi bacaan.
- **Create:** `test/shared/widgets/interactive_quran_ayah_test.dart`
  - Uji perenderan kata, ornamen nomor ayat, dan responsivitas callback tap.

---

## Multi-Agent Work Allocation

1. **Agent 1 (Widget Architect):** Bangun `interactive_quran_ayah.dart` dan tipe data pendukungnya.
2. **Agent 2 (Integration Specialist):** Terapkan pada `AyahHighlightCard` di modul evaluasi.
3. **Agent 3 (Mushaf UI Engineer):** Terapkan pada `MushafScreen` untuk pengalaman tilawah standar Kemenag.
4. **Agent 4 (Quality & Test Sentinel):** Jalankan uji terarah (*targeted test*) pada widget baru tanpa mengulang 55 test yang sudah disetujui.

---

## Task 1: Create `InteractiveQuranAyah` Reusable Widget (Agent 1)

**Files:**
- Create: `lib/shared/widgets/interactive_quran_ayah.dart`

- [ ] **Step 1: Write `interactive_quran_ayah.dart`**

```dart
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../app/theme.dart';

enum QuranWordStatus {
  normal,
  approved,
  tajweedWarn,
  makhrajError,
}

class QuranWordItem {
  const QuranWordItem({
    required this.text,
    this.status = QuranWordStatus.normal,
    this.note,
    this.payload,
  });

  final String text;
  final QuranWordStatus status;
  final String? note;
  final Object? payload;
}

class InteractiveQuranAyah extends StatelessWidget {
  const InteractiveQuranAyah({
    required this.words,
    required this.ayahNumber,
    this.onWordTap,
    this.fontSize = 28.0,
    this.lineHeight = 2.2,
    this.textAlign = TextAlign.justify,
    super.key,
  });

  final List<QuranWordItem> words;
  final int ayahNumber;
  final void Function(QuranWordItem word)? onWordTap;
  final double fontSize;
  final double lineHeight;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Text.rich(
        TextSpan(
          children: [
            for (final word in words) ...[
              TextSpan(
                text: word.text,
                style: TextStyle(
                  fontFamily: 'LPMQIsepMisbah',
                  fontFamilyFallback: const [
                    'Noto Naskh Arabic',
                    'Amiri',
                    'Traditional Arabic',
                    'Arial',
                  ],
                  fontSize: fontSize,
                  height: lineHeight,
                  color: _textColor(word.status),
                  backgroundColor: _badgeColor(word.status),
                  decoration: _textDecoration(word.status),
                  decorationColor: _underlineColor(word.status),
                  decorationThickness: 2.0,
                ),
                recognizer: onWordTap == null
                    ? null
                    : (TapGestureRecognizer()..onTap = () => onWordTap!(word)),
              ),
              const TextSpan(text: ' '),
            ],
            TextSpan(
              text: '\u06DD${_toArabicNumber(ayahNumber)} ',
              style: TextStyle(
                fontFamily: 'LPMQIsepMisbah',
                fontFamilyFallback: const [
                  'Noto Naskh Arabic',
                  'Amiri',
                  'Traditional Arabic',
                  'Arial',
                ],
                fontSize: fontSize * 0.85,
                color: AppColors.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        textAlign: textAlign,
      ),
    );
  }

  Color _textColor(QuranWordStatus status) => switch (status) {
    QuranWordStatus.makhrajError => const Color(0xFFDC2626),
    QuranWordStatus.tajweedWarn => const Color(0xFFB45309),
    QuranWordStatus.approved => const Color(0xFF15803D),
    QuranWordStatus.normal => AppColors.navy,
  };

  Color? _badgeColor(QuranWordStatus status) => switch (status) {
    QuranWordStatus.makhrajError => const Color(0xFFFEE2E2),
    QuranWordStatus.tajweedWarn => const Color(0xFFFEF3C7),
    QuranWordStatus.approved => const Color(0xFFDCFCE7),
    QuranWordStatus.normal => null,
  };

  TextDecoration _textDecoration(QuranWordStatus status) => switch (status) {
    QuranWordStatus.makhrajError => TextDecoration.underline,
    QuranWordStatus.tajweedWarn => TextDecoration.underline,
    _ => TextDecoration.none,
  };

  Color _underlineColor(QuranWordStatus status) => switch (status) {
    QuranWordStatus.makhrajError => const Color(0xFFDC2626),
    QuranWordStatus.tajweedWarn => const Color(0xFFCA8A04),
    _ => Colors.transparent,
  };

  static String _toArabicNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => String.fromCharCode(0x0660 + int.parse(m[0]!)),
    );
  }
}
```

---

## Task 2: Integrate into `AyahHighlightCard` (Agent 2)

**Files:**
- Modify: `lib/features/evaluation/presentation/widgets/ayah_highlight_card.dart`

- [ ] **Step 1: Update `AyahHighlightCard` to use `InteractiveQuranAyah`**
  - Konversi list `result.highlights` menjadi list `QuranWordItem`.
  - Pasang `InteractiveQuranAyah` di dalam card.
  - Saat kata diketuk, panggil `WordDetailSheet.show(context, segment)`.
  - Pertahankan `HighlightLegend` dan label panduan ketuk.

---

## Task 3: Upgrade `MushafScreen` with Kemenag Layout (Agent 3)

**Files:**
- Modify: `lib/features/mushaf/presentation/screens/mushaf_screen.dart`

- [ ] **Step 1: Render Surat Al-Fatihah (Ayat 1-7) dengan `InteractiveQuranAyah`**
  - Susun 7 ayat Al-Fatihah dengan format kata per kata.
  - Setiap ayat memiliki nomor ayat ornamen Kemenag `\u06DD`.
  - Berikan interaksi ketuk kata yang menampilkan modal nama surat dan arti kata.

---

## Task 4: Targeted Unit & Widget Testing (Agent 4 - Test Sentinel)

**Files:**
- Create: `test/shared/widgets/interactive_quran_ayah_test.dart`

- [ ] **Step 1: Write targeted tests for `InteractiveQuranAyah`**
  - Uji apakah seluruh teks kata terender dengan baik.
  - Uji apakah nomor ayat terformat ke numeral Arab (`۱`, `۲`, dst).
  - Uji callback saat kata diketuk.
- [ ] **Step 2: Run ONLY targeted test**
  - Jalankan `flutter test test/shared/widgets/interactive_quran_ayah_test.dart`.
  - Dilarang re-run 55 test yang sudah disetujui untuk menghemat resource dan waktu.
- [ ] **Step 3: Run `flutter analyze`**
  - Pastikan `0 issues found`.
