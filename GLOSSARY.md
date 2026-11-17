# GLOSSARY

Canonical domain vocabulary for Sobat Ngaji.

---

### PageRecitationSession
Sesi latihan membaca Al-Qur'an berbasis 1 halaman mushaf penuh (15 baris). Mengelola lifecycle perekaman audio, streaming alignment, penguncian navigasi, dan kalkulasi hasil akhir.

### Streaming Alignment
Mekanisme pencocokan audio pengguna secara realtime per-chunk menggunakan ASR/Sherpa-ONNX dan WebSocket terhadap teks rujukan mushaf, menggerakkan sorotan kata (*current focus*) saat pembacaan berlangsung.

### PageCoverage
Persentase ketercakupan pembacaan pada satu halaman yang dihitung dari total kata/kalimat yang berhasil diidentifikasi dibandingkan total kata pada halaman tersebut, dengan penalti bobot untuk kata yang salah atau kurang tepat.

### WordEvaluationStatus
Status evaluasi fonetik dan tajwid pada tiap token kata di halaman mushaf:
- `read`: Terbaca dengan benar dan sesuai kaidah.
- `needsCheck`: Terdapat keraguan pada makhraj atau mad/harakat yang perlu diperiksa.
- `needsRetry`: Kesalahan nyata pada lafal atau tajwid yang wajib diulang.
- `unrecited`: Belum atau tidak sempat dibaca dalam sesi terkait.

### SequenceMetrics
Metrik evaluasi objektif berbasis perbandingan sekuensial teks rujukan vs transkripsi/pelafalan aktual pengguna:
- **PER (Phoneme Error Rate)**: Rasio kesalahan fonem terhadap total fonem rujukan.
- **CER (Character Error Rate)**: Rasio kesalahan karakter/huruf Arab.
- **WER (Word Error Rate)**: Rasio kesalahan tingkat kata.
- **InferenceLatency**: Waktu pemrosesan model inferensi (milidetik per-chunk / per-sesi).

### PageEvaluationReport
Ringkasan evaluasi akhir setelah sesi perekaman satu halaman selesai atau dihentikan, memuat `PageCoverage`, `PageScore`, rincian `WordEvaluationStatus`, daftar kesalahan tajwid spesifik, serta `SequenceMetrics` (PER, CER, Latensi).

### VerseFlowSession
Sesi tilawah dan koreksi wicara beruntun melintasi seluruh ayat dalam satu surah utuh (Model Yasin). Menjaga state kursor aktif, auto-scroll viewport ke kartu ayat yang sedang dibaca, serta mengagregasi skor per-ayat maupun skor kumulatif surah.

### AyahScoreCard
Kartu metrik dan status evaluasi pada masing-masing kartu ayat di Model Yasin: menampilkan persentase akurasi, status kelulusan ayat (Passed/Review/Retry), serta tombol evaluasi mikro (Drill Ayat).

### AdaptiveRecitationPersona
Tingkat kemahiran evaluasi santri berbasis taksonomi makhraj (`RecitationLevel`):
- **Pemula (Ibtida'i)**: Penalti longgar untuk fonem satu organ (mutaqaribain), toleransi mad, passing grade 70%.
- **Menengah (Mutawassith)**: Penalti moderat pada mutajanisain dan kaidah mad/ghunnah, passing grade 80%.
- **Mahir (Talaqqi/Tahsin)**: Penalti ketat seluruh variasi makhraj dan durasi ketukan akustik, passing grade 90%.

### PlacementDiagnosticTest
Sesi uji penempatan awal (Grill Test) setelah login pertama kali. Menguji 3–5 sampel pelafalan ayat/makhraj kritis untuk mengukur Weighted Levenshtein Distance dasar, merekomendasikan level yang paling cocok, namun keputusan akhir level tetap dipilih secara mandiri oleh santri.

### ResearchTelemetryHUD
Heads-Up Display mengambang di bagian atas layar bacaan yang menyajikan telemetri komputasi on-device secara realtime (Inference Latency ms, Frame/Chunk processing time, live WER/CER, dan status Zipformer) untuk kebutuhan validasi eksperimen skripsi.

### SessionNavigationLock
Keadaan protektif saat perekaman sedang aktif yang menonaktifkan gesture swipe dan tombol pindah halaman, serta mencegat tombol kembali dengan dialog konfirmasi pembatalan sesi (*discard recording*).
