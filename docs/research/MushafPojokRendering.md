# Riset & Arsitektur Rendering Mushaf Pojok 15 Baris (QCF Hafs V2)

## Ringkasan Eksekutif
Riset berbasis repositori produksi resmi Quran.com (`quran/quran.com-frontend-next`) dan Flutter `qcf_quran`. 
Mushaf Ayat Pojok 15 baris yang presisi tepi-ke-tepi tanpa distorsi vertikal dicapai dengan menggunakan **Font King Fahd Quran Printing Complex (QCF V2)** yang dipetakan per halaman (`p1.ttf` s/d `p604.ttf`). 
Sobat Ngaji mengadopsi pola **On-Demand Font Loading + Surrounding Preload Spreading (Radius ±5 Halaman)** dengan fallback instan ke font Uthmani Kemenag.

---

## 1. Bagaimana Aplikasi Leading Meratakan Baris (Justify Tanpa Distorsi)
Sumber: `src/components/QuranReader/ReadingView/Line.tsx` & `Line.module.scss` (Quran.com Next.js).
- **Mekanisme Utama:** Setiap baris ayat dirender dalam container RTL dengan `display: flex; justify-content: space-between`.
- **Bukan Font Scaling Vertikal:** Huruf tidak direntangkan tingginya. Jarak alami antar-kata (`space-between`) menyerap selisih lebar.
- **Pengecualian Rata Tengah (`pageUtils.ts`):**
  - Halaman 1 (Al-Fatihah) dan Halaman 2 (Awal Al-Baqarah) seluruh barisnya di-center (`MainAxisAlignment.center`).
  - Baris terakhir surah tertentu yang pendek (contoh: hal 255 baris 2, hal 528 baris 9, hal 604 baris 4, 9, 14, 15) dipaksa rata tengah, tidak di-justify agar tidak renggang aneh.

---

## 2. Karakteristik Font QCF V2 (Madani 15 Lines)
Sumber: `quran.com-frontend-next/public/fonts/quran/hafs/v2/ttf/`.
- **604 File Font Mandiri:** Setiap halaman mushaf memiliki satu file font TTF berukuran ~80KB – 120KB (total ~35MB jika di-bundle utuh).
- **Glyph per Kata:** API Quran.com v4 menyediakan field `code_v2`. Tiap kata dan nomor ayat diwakili oleh 1 karakter unicode Private Use Area (PUA) yang sudah mencakup ligatur kaligrafi lengkap.
- **Nomor Ayat Terintegrasi:** Simbol bulat nomor ayat beserta angka Arab di dalamnya adalah 1 karakter glyph tersendiri di akhir ayat.

---

## 3. Pewarnaan Tajwid & Interaktivitas Kata
1. **Tap Kata:** Setiap kata QCF dibungkus `GestureDetector` dengan ID `location` (`surah:ayah:word`). Seleksi kata, bookmark, dan pemutaran murattal per kata tetap presisi 100%.
2. **Pewarnaan Tajwid:**
   - Glyph QCF V2 adalah font vektor berbasis kurva TTF. Properti `TextStyle(color: ...)` mewarnai huruf secara langsung.
   - Deteksi tajwid memanfaatkan field `text_uthmani_tajweed` atau `TajweedColorizer.detectRule(word.textUthmani)`.
   - Feedback evaluasi mic AI (benar/salah) mengaplikasikan warna latar (`DecoratedBox(color: ...)`) atau warna teks pada kata aktif.

---

## 4. Arsitektur Distribusi Font: On-Demand Cache + Preload Spreading
Untuk menjaga ukuran unduhan awal aplikasi Sobat Ngaji tetap ringan (~15 MB):
1. **Prioritas Utama (Current Page):** Halaman yang dibuka dicek di memory & storage lokal (`<app_docs>/qcf_fonts/p{page}.ttf`). Jika belum ada, diunduh via CDN raw GitHub Quran.com dan didaftarkan ke engine Flutter via `FontLoader('QCF_P$page')`.
2. **Spreading Preload (Radius ±5 Halaman):** Saat halaman $N$ dibuka, background worker otomatis mengunduh halaman $[N-5 \dots N+5]$ secara asinkron tanpa membebani thread rendering UI.
3. **Offline Permanen:** Font yang telah tersimpan di disk langsung dimuat secara instan saat dibuka kembali tanpa koneksi internet.
4. **Zero-Lag Fallback:** Jika koneksi lambat, layar sementara menggunakan font bawaan `LPMQIsepMisbah` (Uthmani Kemenag), lalu otomatis bertransisi ke QCF begitu file siap.

---

## 5. QCF V4 (COLRv1) vs QCF V2 (Solid) vs Unicode LPMQ (Kemenag)

### Mengapa QCF V4 Tampak Seperti Coretan / Hollow di Flutter?
- **Arsitektur Font COLRv1 + CPAL**: Font QCF V4 (`qcf4_tajweed`) memecah 1 glyph kata menjadi banyak lapisan vektor pecahan (Layer 0 untuk outline kerangka luar, Layer 1+ untuk warna tajwid). Format ini dirancang khusus untuk engine browser modern (Chromium).
- **Limitasi Text Engine Mobile**: Flutter (`libtxt` / `SkParagraph` di atas Impeller/Skia) pada Android/iOS tidak memproses tabel warna `COLRv1` secara native ketika diberi `TextStyle(color)`. Engine mematikan tabel `COLR` dan memaksa me-render **Layer 0 (Fallback Outline mentah)**, sehingga di layar muncul bentuk coretan kosong (*hollow*), garis luar bolong, atau pecahan harakat bertabrakan.

### Matriks Pemilihan Engine Sobat Ngaji

| Kebutuhan Fitur | QCF V2 (`v2/ttf/p*.ttf`) | QCF V4 (`qcf4`) | Unicode Kemenag (`LPMQ_IsepMisbah.ttf`) |
| :--- | :--- | :--- | :--- |
| **Bentuk Vektor di Flutter** | 100% Solid & Padat | Rusak / Coretan Hollow | 100% Solid & Padat |
| **Layout 15 Baris Pojok** | Pixel-perfect (1 kata = 1 glyph) | Coretan | Presisi via `Row(spaceBetween)` |
| **Evaluasi Suara per Kata Utuh** | Didukung (cocok mode Hafalan) | Tidak fleksibel | Didukung |
| **Evaluasi Suara per Huruf / Makhraj** | **Tidak Bisa** (glyph menyatu) | **Tidak Bisa** | **Bisa 100%** via `splitWordIntoLetterClusters` |
| **Standar Rasm Indonesia** | Madinah | Madinah | **Kemenag RI (Resmi)** |

### Keputusan Arsitektur:
1. **Engine Utama**: Menggunakan **Font Unicode Resmi Kemenag `LPMQ_IsepMisbah.ttf`** dengan pemetaan cluster huruf aman ligatur (`ArabicGraphemeSegmenter`). Memberikan fleksibilitas penuh untuk menandai huruf/harakat yang salah tajwid atau makhraj tanpa memutus ligatur kaligrafi.
2. **Engine Alternatif (Mode Madinah 15-Baris Solid)**: Menggunakan **QCF V2 Monochrome** (`https://static.qurancdn.com/fonts/quran/hafs/v2/ttf/p{page}.ttf`), bukan QCF V4.
3. **Jika Ingin Menghidupkan V4**: Seluruh 604 file TTF V4 wajib di-flatten (dihapus tabel `COLR`/`CPAL` dan di-`removeOverlaps` via `fontTools` + `skia-pathops`) sebelum dimasukkan ke aplikasi Flutter.

---

## Status Implementasi
- [x] Service `QcfFontService` (`lib/features/mushaf/domain/services/qcf_font_service.dart`)
- [x] Controller Riverpod `qcfPageFontProvider` (`lib/features/mushaf/presentation/controllers/qcf_font_controller.dart`)
- [x] Model `QuranWord` mendukung `codeV2` & `qcfText`
- [x] Renderer `MushafPageTextView` mendukung font dinamis `QCF_P$page`, aturan `spaceBetween`, dan center-alignment canonical.
