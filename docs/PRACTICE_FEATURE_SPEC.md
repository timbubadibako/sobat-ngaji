# Spesifikasi Modul Latihan (Hybrid Practice, In-Card Drill, & Jembatan Mushaf)

Dokumen ini mendefinisikan arsitektur dan alur interaksi modul **Latihan (Practice)** Sobat Ngaji: pendekatan Hybrid (In-Card Micro-Drill vs Full Guided Screen), integrasi katalog adaptif berbasis huruf lemah, jembatan Mushaf ke Latihan, dan standardisasi tipografi kaligrafi resmi.

---

## 1. Pendekatan Hybrid: In-Card Micro-Drill vs Layar Pembahasan Penuh

Untuk menyeimbangkan antara kecepatan latihan kilat (*zero friction*) dan pemahaman talaqqi mendalam, sistem membagi latihan ke dalam dua mode:

```
                                 MODUL LATIHAN
                                       │
            ┌──────────────────────────┴──────────────────────────┐
            ▼                                                     ▼
   [ Mode In-Card Drill ]                              [ Mode Guided Practice ]
  • Khusus Micro-Drill Huruf Lemah                    • Khusus Frasa / Ayat Kurasi
  • Rekam langsung di dalam kartu (3-5 detik)         • Buka Layar Pembahasan Detail
  • Kartu flip/morph menampilkan skor & warna         • Listen Qari ➔ Record ➔ Evaluate
  • Lokasi: Home Hero & Tab Latihan Kilat             • Lokasi: Katalog Latihan & Lembar Mushaf
```

### A. Mode 1: In-Card Micro-Drill (Rekam Langsung di Dalam Kartu)
* **Tujuan**: Latihan kilat makhraj huruf yang masih lemah (diambil dari Insight, misal huruf `ض`, `ح`, `خ`).
* **Durasi**: $3 - 5$ detik per percobaan.
* **Interaksi State**:
  1. **Idle State**:
     - Kartu menampilkan 1 kata/frasa target (misal: `وَٱلضُّحَىٰ`).
     - Badge huruf fokus: `Huruf ض (Tepi Lidah)`.
     - Tombol mikrofon di dalam kartu: *"Tahan untuk rekam"* (*Hold to Record*) atau *Tap to Record*.
  2. **Recording State**:
     - Animasi gelombang suara mini berdenyut di dalam kartu.
     - Audio direkam via `AudioRecorderService` (PCM 16kHz).
  3. **Evaluation State (Flip / Morph)**:
     - Dalam $< 300\text{ ms}$, kartu bertransisi menampilkan skor kecocokan (misal: $88\%$).
     - Huruf target langsung disorot:
       - **Hijau**: Makhraj bersih.
       - **Kuning**: Butuh penyesuaian harakat/panjang.
       - **Merah**: Tertukar huruf lain (misal `ض` terbaca `د`).
     - Tombol dengarkan audio qari untuk kata tersebut + tombol coba lagi.
     - **Santri tidak berpindah layar sama sekali**.

### B. Mode 2: Guided Practice (Layar Pembahasan Detail)
* **Tujuan**: Membedah ayat penuh atau potongan surah secara menyeluruh.
* **Alur Talaqqi**:
  1. **Listen (Dengarkan)**: Pemutar audio murottal qari (Syaikh Misyari Rasyid) dengan waveform interaktif.
  2. **Study (Pelajari)**: Teks Arab kaligrafi LPMQ Kemenag dengan terjemahan bahasa Indonesia, tanda waqaf, dan fokus hukum tajwid.
  3. **Record (Rekam)**: Masuk ke `RecordingScreen` dengan visualizer spectrum live dan streaming alignment.
  4. **Evaluate & Compare (Evaluasi & Bandingkan)**: `EvaluationResultScreen` menampilkan skor komposit, status kata per kata, dan pemutar audio pembanding: **Suaramu vs Suara Qari**.

---

## 2. Katalog Latihan Adaptif (Adaptive Practice Catalog)

Katalog di tab Latihan (`PracticeScreen`) tidak lagi statis, melainkan terbagi ke dalam 3 segmen terarah:

```
┌────────────────────────────────────────────────────────┐
│  [ Fokus Huruf Lemah ]   [ Kurikulum Tahsin ]   [ Juz 30 ]  │
└────────────────────────────────────────────────────────┘
```

### 1. Segmen 1: Fokus Huruf Lemahmu (Smart Priority)
* Membaca riwayat evaluasi dari `InsightRepository` dan sesi tilawah mushaf.
* Huruf dengan skor $< 70\%$ diprioritaskan menjadi kartu latihan teratas:
  - Contoh: Jika santri sering salah di huruf `ض`, muncul materi khusus latihan `Al-Fatihah: 7 (غير المغضوب)` dan `Ad-Dhuha: 1 (والضحى)`.
* Dilengkapi kartu **In-Card Micro-Drill** untuk pemanasan cepat.

### 2. Segmen 2: Kurikulum Tahsin Bertahap (Step-by-Step Curriculum)
* **Level 1: Makharijul Huruf Dasar**:
  - Huruf Tenggorokan (Al-Halq): `ء هـ ع ح غ خ`
  - Huruf Lidah (Al-Lisan): `ق ك ش ج ي ض ص س ز ط د ت ظ ذ ث ر ن ل`
  - Huruf Dua Bibir (Asy-Syafatain): `ف ب م و`
* **Level 2: Harakat Presisi & Mad Thabi'i**:
  - Menghindari vokal miring (e/o) pada fathah dan dhammah.
  - Panjang 2 harakat stabil.
* **Level 3: Hukum Nun Sukun & Tanwin**:
  - Latihan Idgham, Ikhfa, Iqlab, Idzhar.
* **Level 4: Qalqalah & Sifat Huruf**:
  - Qalqalah Sughra vs Kubra, Tafkhim (tebal) vs Tarqiq (tipis).

### 3. Segmen 3: Pilihan Juz 'Amma (Juz 30)
* Surah-surah pendek favorit yang paling sering dibaca saat salat (An-Nas s/d Ad-Dhuha).

---

## 3. Jembatan Mushaf $\rightarrow$ Latihan ("Latih Ayat Ini")

Menghubungkan tilawah lembaran penuh di Mushaf dengan latihan perorangan di modul Practice.

### Skenario Penggunaan:
1. Santri sedang membaca halaman mushaf 15-baris di `MushafReaderScreen`.
2. Santri merasa kesulitan membaca suatu ayat panjang atau ayat yang memiliki hukum tajwid rumit.
3. Santri melakukan **Long-Press (Tekan Lama) pada Ayat Terkait**:
   - Muncul opsi melayang:
     - 🔊 *Dengarkan Murottal Ayat Ini*
     - 🎯 **Latih Ayat Ini di Mode Talaqqi** (Jembatan ke Practice)
     - 📋 *Salin Teks Ayat*
4. Santri mengetuk **\"Latih Ayat Ini di Mode Talaqqi\"**:
   - Aplikasi otomatis membuka `PracticeDetailScreen` untuk ayat spesifik tersebut.
   - Santri dapat mendengarkan qari berulang kali, merekam per-ayat, dan melihat evaluasi komparatif secara mendalam.
5. Selesai latihan, menekan tombol kembali akan langsung mengembalikan santri ke posisi halaman mushaf sebelumnya tanpa kehilangan state membaca.

---

## 4. Standardisasi Tipografi Kaligrafi (LPMQ Kemenag)

* **Masalah**: Layar `PracticeDetailScreen` (`AyahCard`) sebelumnya menggunakan font bawaan sistem HP yang tipis dan generik.
* **Spesifikasi Baru**:
  - Seluruh teks Arab di kartu latihan dan layar detail wajib menggunakan widget `InteractiveQuranAyah` dengan font resmi **`LPMQIsepMisbah`** (didukung fallback `Noto Naskh Arabic` dan `Amiri`).
  - Ukuran font standar: `32 dp` dengan line height `2.2` untuk kenyamanan visual membaca harakat dan tanda waqaf.
  - Tanda nomor ayat di ujung ayat menggunakan ornamen bingkai resmi Kemenag (`۝` / Ayah End Symbol).

---

## 5. Ringkasan Evaluasi & Audio Pembanding

Pada `EvaluationResultScreen`, komponen difokuskan murni pada perbaikan bacaan santri:
* **Audio Comparison Player**:
  - Tombol 1: **Dengarkan Suaramu** (rekaman audio santri).
  - Tombol 2: **Dengarkan Qari** (referensi qari resmi).
  - Membantu santri melakukan introspeksi mandiri (*self-auditing*) terhadap irama dan artikulasi suara.
* **Aksi Selanjutnya**:
  - Tombol **Ulangi Rekaman** (jika skor $< 80$).
  - Tombol **Lanjut ke Ayat Berikutnya** atau **Buka Insight**.
