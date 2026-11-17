# Spesifikasi Sistem, Fitur, Alur & Audit Sobat Ngaji

Dokumen ini memetakan kondisi arsitektur, daftar fitur riil yang ada, alur aplikasi saat ini, perbandingan dengan kondisi ideal (*yang seharusnya*), serta katalog bug dan gap teknis yang perlu diperbaiki.

---

## 1. Identitas Sistem & Tech Stack

- **Nama Produk**: Sobat Ngaji
- **Platform**: Flutter (Android & iOS)
- **Kategori**: Islamic EdTech / AI Quran Learning & Recitation Companion
- **Arsitektur State & DI**: Riverpod 2.6.x (Feature-first architecture)
- **Navigasi**: GoRouter 17.x (Declarative routing + ShellRoute bottom dock dengan 5 menu: Home, Mushaf, Latihan, Insight, Profil - detail lengkap di `docs/NAVIGATION_ARCHITECTURE.md`)
- **Engine Speech Recognition (Dual Mode)**:
  - **Local Offline ASR**: Sherpa-ONNX Zipformer (`sherpa_onnx 1.13.4`, model `zipformer2_ctc` 16kHz) + `LocalEvaluationService` (Dynamic Programming word partition, edit distance Levenshtein).
  - **Cloud Hybrid ASR**: FastAPI WebSocket/HTTP (`/ws/recitation/stream`, Wav2Vec2 + CTC alignment).
- **Audio Capture & Playback**: `record` (PCM WAV 16kHz mono), `just_audio`.
- **Render Kaligrafi & Rasm**: Font Kemenag RI (LPMQ Isep Misbah TTF via dynamic bootstrap), Rasm Utsmani Madinah/Kemenag, format Mushaf Ayat Pojok 15-baris fitted slot.

---

## 2. Fitur yang ADA (Existing Features)

### A. Autentikasi & Sesi
- **Splash Screen**: Animasi gelombang frekuensi spectrum + auto session restore.
- **Login & Sign Up**: Form validasi email, password, nama, dan secure storage token.
- **Bypass Mode**: Pengaturan `AppConfig.authBypassEnabled` dan `splashBypassEnabled` untuk dev/testing cepat.

### B. Home / Dashboard
- **Daily Qira Hero**: Kartu utama penunjuk latihan harian dengan progress bar & CTA langsung.
- **AI Greeting**: Sapaan personal cerdas berbasis waktu dan performa belajar.
- **Weekly Snapshot**: Ringkasan streak mingguan, rata-rata skor, dan total latihan.
- **Quick Practice Stack**: Kartu rekomendasi materi latihan berikutnya.

### C. Latihan Per-Ayat (Practice Module)
- **Practice List**: Katalog ayat/surah kurasi dengan indikator level kesulitan dan status selesai.
- **Practice Detail**: Tampilan kaligrafi ayat perorangan, terjemahan, dan kartu pemutar audio murottal qari (JustAudio) lengkap dengan waveform.

### D. Perekaman & Evaluasi Per-Ayat (Single Ayah Recitation)
- **Audio Recorder**: Rekaman 16kHz WAV PCM dengan penanganan permission mikrofon.
- **Streaming Pipeline**: Pengiriman chunk audio ke WebSocket backend dengan fallback upload audio utuh.
- **Live Spectrum Waveform**: Visualisasi gelombang desibel live saat user melafalkan ayat.
- **Live Alignment Text**: Teks Arab berubah warna inline saat dibaca.
- **Evaluation Result Screen**:
  - Skor Kecocokan Komposit (0–100) dan Confidence Level.
  - Narasi AI Summary & Rekomendasi tindak lanjut talaqqi.
  - Highlighted Ayah Card: segmentasi status kata (`passed`, `needsCheck`, `needsRetry`).
  - **Word Detail Sheet**: Bottom sheet modal menampilkan perbandingan target fonem vs fonem terdeteksi, catatan artikulasi makhraj/talaqqi, dan audio murottal kata terkait.
  - **Research Metrics Card**: Metrik penelitian empiris (CER, PER, WER, Latency ms, deviasi formant akustik F1/F2).

### E. Insight & Analitik Huruf
- **Weekly Score Trend**: Grafik perkembangan skor latihan mingguan.
- **Letter Mastery**: Visualisasi penguasaan huruf hijaiyah (radar & bar chart).
- **Weak Letters Detection & Smart Suggestion**: Kartu deteksi huruf yang paling sering salah makhraj beserta saran latihan fokus.
- **Activity Heatmap**: Kalender keaktifan tilawah harian.

### F. Mushaf Reader & Tilawah Halaman Penuh (Full Page Recitation)
- **Quran Index Screen**: Tab Surah (1–114), Juz (1–30), dan Halaman (1–604) dengan filter pencarian instan.
- **Layout 15-Baris Mushaf Pojok**:
  - Canvas presisi 15 slot tanpa vertical scroll (fitted lines).
  - Teks kaligrafi HarfBuzz Kemenag LPMQ Isep Misbah dengan rendering ligatur dan waqaf mandiri (zero dotted circle).
- **Focus Mode**: Tap sekali pada area kosong canvas untuk menyembunyikan/menampilkan header dan bottom bar.
- **Floating Bottom Bar**: Navigasi halaman sebelumnya/selanjutnya, tombol kapsul tilawah AI (Mulai Latihan / Berhenti / Latihan Ulang), dan mini-wave visualizer.
- **Pengaturan Tampilan**: Bottom sheet untuk scaling ukuran font dan toggle warna tajwid otomatis.
- **Pita Legenda Tajwid**: Penjelasan warna hukum tajwid (Mad, Ghunnah, Iqlab, Qalqalah).
- **Mesin Tilawah Kontinyu Halaman Penuh (`PageReadingController`)**:
  - **Sliding-Window Kata**: Sliding window berukuran 8 kata yang dinamis bergerak maju melintasi batas ayat tanpa macet saat wasal.
  - **Penolakan Noise / Suara Ngasal**: Input dengan similarity $< 35\%$ ditahan pada status `pending` (kursor tidak maju dan tidak meloloskan kata).
  - **Kursor Tilawah Aktif**: Kata yang sedang dibaca disorot dengan warna biru safir lembut.
  - **Pewarnaan Real-time**:
    - Hijau (`passed`): Kesesuaian fonem $\ge 85\%$.
    - Kuning (`tajweedWarn`): Peringatan harakat/mad/ghunnah ($60\% - 84\%$).
    - Merah (`makhrajError`): Kesalahan makhraj ($35\% - 59\%$).
  - **Inspeksi Kesalahan Interaktif**: Tap kata kuning atau merah langsung membuka `WordDetailSheet` di atas canvas mushaf untuk melihat fonem yang salah dan catatan talaqqi.
  - **Preservasi Hasil Evaluasi**: Highlight warna tetap bertahan di halaman setelah summary sheet ditutup, dengan badge skor komposit di header dan opsi latihan ulang.

---

## 3. Alur Aplikasi Saat Ini (Current Implemented Flows)

```
[Splash Screen] ──(Session Check)──┬──[Belum Login] ──> [Login / Signup]
                                    │                           │ (Sukses)
                                    └──[Sudah Login] ───────────┴──> [Home Screen]
```

### Alur A: Latihan Per-Ayat Terarah (Guided Practice Flow)
1. **Home Screen**: User melihat Daily Qira atau kartu Continue Learning $\rightarrow$ Tap "Mulai Latihan".
2. **Practice Screen / Detail**: User membuka detail ayat $\rightarrow$ Mendengarkan audio murottal qari per ayat.
3. **Recording Screen**: User tap "Lanjut ke Rekaman" $\rightarrow$ Tap tombol mikrofon $\rightarrow$ Rekam audio per-ayat (Waveform live + streaming ASR) $\rightarrow$ Tap Selesai.
4. **Evaluation Screen**: Menampilkan skor komposit, status kata per kata, metrik riset, serta komparasi fonem jika kata di-tap $\rightarrow$ Tap "Lanjut" atau "Ulangi".
5. **Insight Screen**: Progres latihan tercatat di statistik mingguan dan radar huruf.

### Alur B: Tilawah Mandiri Satu Halaman Penuh Mushaf (Full Page Flow)
1. **Mushaf Index**: User memilih nomor halaman (1–604) atau nomor surah.
2. **Mushaf Reader Screen**: Halaman 15-baris terbuka secara penuh (fit to screen).
3. **Mulai Tilawah**: User menekan tombol "Mulai Latihan" di floating bottom bar.
4. **Pembacaan Mengalir**: User melafalkan ayat secara bersambung (wasal).
   - Kursor biru safir berpindah otomatis mengikuti kata yang sedang dibaca.
   - Kata yang sudah selesai langsung diberi highlight warna (Hijau / Kuning / Merah).
   - Suara hening atau desah napas tidak memajukan kursor.
5. **Penyelesaian**: User menekan "Berhenti" atau membaca sampai kata terakhir baris 15.
6. **Summary Sheet**: Muncul bottom sheet rekapitulasi performa (CER, PER, WER, Composite Score, Latency).
7. **Inspeksi & Evaluasi Mandiri**:
   - User menutup sheet $\rightarrow$ Teks mushaf tetap berwarna.
   - User mengetuk kata merah/kuning $\rightarrow$ Muncul modal fonem detail & catatan perbaikan makhraj.
   - User dapat menekan "Latihan Ulang" untuk mengulang halaman atau pindah ke halaman berikutnya.

---

## 4. Fitur & Alur YANG SEHARUSNYA (Target / Ideal State)

Meskipun fondasi tilawah per-ayat dan per-halaman sudah berjalan, terdapat beberapa diskoneksi arsitektural yang harus disatukan agar aplikasi menjadi ekosistem yang kohesif:

```
[Target Architecture: Unified Recitation & Learning Engine]
        ┌────────────────────────────────────────────────────────┐
        │                     Home Dashboard                     │
        │  (Daily Target • Streak • Recitation Minutes • Score)  │
        └───────────────┬────────────────────────┬───────────────┘
                        │                        │
       ┌────────────────▼─────────┐    ┌─────────▼───────────────┐
       │   Mode Latihan Per-Ayat   │    │  Mode Mushaf 15-Baris   │
       │   (Talaqqi Interaktif)   │    │  (Tilawah Halaman Penuh)│
       └────────────────┬─────────┘    └─────────┬───────────────┘
                        │                        │
                        │   Hasil Evaluasi Kata  │
                        │   (Kuning & Merah)     │
                        └───────────┬────────────┘
                                    ▼
       ┌────────────────────────────────────────────────────────┐
       │           Drill Bank & Smart Recommendation            │
       │  "Latih Kata Ini" langsung tanpa rekam ulang 1 halaman │
       │  Update Letter Mastery & Radar Huruf di Insight Tab    │
       └────────────────────────────────────────────────────────┘
```

### 1. Sinkronisasi Data Mushaf ke Home & Insight (Unified Metrics)
- **Kondisi Saat Ini**: Evaluasi tilawah Mushaf Reader berjalan lokal di memori `PageReadingController` dan belum mengupdate data `HomeSummary` (streak, menit tilawah harian) maupun `WeeklyInsight` (penguasaan huruf).
- **Yang Seharusnya**:
  - Setelah menyelesaikan tilawah satu halaman, skor dan durasi tilawah otomatis tersimpan ke local database (Hive/SQLite) dan terkirim ke backend.
  - Kata-kata yang ditandai merah/kuning di halaman mushaf langsung diurai menjadi data `LetterInsight` yang memperbarui radar penguasaan huruf di tab Insight.

### 2. Fitur "Latih Kata Ini" (Single-Word Targeted Drill)
- **Kondisi Saat Ini**: Jika user melakukan kesalahan pada kata tertentu di halaman (misal: kata ke-12 kuning/merah), user hanya bisa melihat modal detail. Jika ingin mencoba lagi, user harus me-reset dan membaca ulang seluruh halaman.
- **Yang Seharusnya**:
  - Di dalam `WordDetailSheet`, tersedia tombol **"Latih Kata Ini"**.
  - Menekan tombol ini membuka mini recorder mikrofon khusus untuk kata tersebut (1 kata saja), mengevaluasi ulang fonemnya, dan memperbarui status warna kata di halaman mushaf jika pelafalan sudah diperbaiki.

### 3. Mode Ganda Mushaf: Mode Menyimak (Murottal) vs Mode Tilawah (Recite)
- **Kondisi Saat Ini**: Tombol di bottom bar langsung mengaktifkan mikrofon latihan. Audio murottal kata hanya diputar saat kata diklik.
- **Yang Seharusnya**:
  - User dapat memilih mode:
    1. **Mode Simak (Listening)**: Murottal qari berputar otomatis kata demi kata atau ayat demi ayat dengan highlight kursor qari berjalan (membantu user sebelum mencoba membaca sendiri).
    2. **Mode Setoran/Tilawah (Recitation)**: Mikrofon aktif, ASR menganalisis suara user.

### 4. Offline-First Quran Repository & Model Preload
- **Kondisi Saat Ini**: `QuranPageRepository` melakukan fetch live HTTP ke `https://api.quran.com/api/v4/verses/by_page/{n}`. Jika koneksi terputus atau server mengembalikan bad response, halaman gagal dimuat kecuali halaman 1 yang memiliki mock fallback.
- **Yang Seharusnya**:
  - Metadata 604 halaman mushaf (teks Utsmani, tajwid rule, nomor baris, lokasi kata) disimpan secara terkompresi di aset lokal SQLite/JSON (`assets/quran/pages.db`).
  - Model Zipformer diunduh otomatis di latar belakang dengan indikator download progres yang jelas di layar Profil/Pengaturan.

### 5. Rekaman Suara Tilawah Dapat Diputar Ulang (Self-Replay)
- **Kondisi Saat Ini**: Audio rekaman pengguna disimpan dalam file WAV sementara di storage, namun belum ada pemutar audio mandiri di `PageRecitationSummarySheet` untuk mendengarkan kembali rekaman tilawah 1 halaman tersebut.
- **Yang Seharusnya**:
  - User dapat mendengarkan kembali rekaman suara mereka sendiri, membandingkannya berdampingan dengan audio qari per ayat.

---

## 5. Daftar Bug, Gap Teknis & Masalah Aktif

| ID | Modul / Lokasi | Deskripsi Masalah | Dampak | Status |
|---|---|---|---|---|
| **BUG-01** | `test/features/mushaf/mushaf_page_test.dart` | Signature konstruktor controller out-of-sync: `MushafPageController(repo)` kekurangan argumen `_ref`, dan `PageReadingController()` kekurangan parameter `_ref`. | Unit test file gagal kompilasi saat `flutter test`. | Resolved |
| **BUG-02** | `lib/features/local_asr/data/local_evaluation_service.dart` | Algoritma `_selectRepeatAware` pada kasus pengulangan kata yang memburuk (`retry_latest_worse`) memilih kandidat dengan edit distance terkecil (bacaan awal) daripada pelafalan terbaru user. | Gagal mencocokkan fixture evaluasi Python golden (`local_evaluation_service_test.dart`). | Resolved |
| **BUG-03** | `lib/features/mushaf/data/repositories/quran_page_repository.dart` | Memanggil langsung API live `api.quran.com` tanpa bundling data offline untuk halaman selain 1, 2, 4; melempar exception saat offline/test. | Navigasi halaman selain halaman 1 berisiko error jika offline. | Resolved (Bundled + Safe Fallback Generator) |
| **BUG-04** | `lib/features/mushaf/presentation/controllers/page_reading_controller.dart` | Hasil evaluasi halaman mushaf (`SequenceMetrics`, composite score, detail kata) belum disinkronkan ke `HomeRepository` dan `InsightRepository`. | Aktivitas tilawah mushaf tidak menambah streak harian dan tidak tercatat di grafik insight. | Resolved (Auto-invalidate Home & Insight) |
| **BUG-05** | Domain Models | Duplikasi model representasi ayat dan kata antara modul Latihan (`PracticeItem`) dan modul Mushaf (`QuranVerse`, `QuranWord`). | Sulit membuat bridge otomatis dari kesalahan kata di Mushaf menjadi item latihan di tab Practice. | Open |
| **BUG-06** | `lib/features/mushaf/presentation/widgets/mushaf_page_text_view.dart` | Pada perangkat berlayar pendek (rasio layar < 16:9 atau tablet mode landscape), pembagian slot vertikal `constraints.maxHeight / 15` dapat menyebabkan teks terlalu kecil atau terpotong pada batas margin atas-bawah. | Tampilan tidak proporsional pada variasi dimensi perangkat tertentu. | Open |
| **BUG-07** | `lib/features/mushaf/presentation/screens/mushaf_reader_screen.dart` | Audio murottal per kata (`word.audioUrl`) mengandalkan URL audio CDN eksternal yang belum memiliki caching audio lokal. | Audio murottal kata mengalami latency buffering jika koneksi internet lambat. | Open |

---

## 6. Rekomendasi Urutan Solusi (Action Plan)

1. **Sprint Perbaikan Stabilitas (Quick Wins & Test Green)**:
   - Perbaiki signature di `mushaf_page_test.dart` agar seluruh suite test mushaf kembali hijau 100%.
   - Selaraskan logika `_selectRepeatAware` di `LocalEvaluationService` agar memenuhi skenario self-correction / golden fixtures.
2. **Sprint Integrasi Data (Bridge Mushaf $\leftrightarrow$ Home/Insight)**:
   - Hubungkan `stopReading()` pada `PageReadingController` ke `HomeRepository.recordPracticeSession()` dan `InsightRepository.recordLetterStats()`.
   - Pastikan skor tilawah halaman langsung menambah streak di Home.
3. **Sprint Offline-First Mushaf**:
   - Bundling data JSON 604 halaman ke dalam aset lokal atau database SQLite terkompresi.
   - Hapus ketergantungan API network live Quran.com saat membuka halaman mushaf.
4. **Sprint Talaqqi Interaktif Per-Kata**:
   - Tambahkan tombol "Latih Kata Ini" di `WordDetailSheet` dengan mini audio recorder terisolasi untuk satu kata.
