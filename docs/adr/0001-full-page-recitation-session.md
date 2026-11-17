# 1. Full-Page Recitation Architecture (PageRecitationSession)

Date: 2026-10-31

## Status
Accepted

## Context
Sobat Ngaji awalnya mendukung latihan berbasis potongan ayat pendek (`PracticeItem`). Untuk Mushaf Pojok 15 baris resmi Kemenag, dibutuhkan arsitektur pembacaan berkelanjutan satu halaman penuh (`PageRecitationSession`) yang mendukung streaming alignment realtime, evaluasi komprehensif, metrik akademik (skripsi: PER, CER, WER, Latensi), dan pencegahan navigasi tak sengaja.

## Decision
1. **Streaming Alignment**: Menggunakan audio streaming 16kHz mono (WAV/PCM) ke engine recognizer (WebSocket/Sherpa-ONNX) untuk pelacakan kata aktif secara progresif.
2. **Page Coverage & Granular Status**: Pembacaan tidak diwajibkan 15 baris tuntas; kata yang belum terbaca berstatus `unrecited`. Coverage dihitung proporsional terhadap total kata halaman dengan bobot penalti untuk `needsCheck` dan `needsRetry`.
3. **Akademik & Sequence Metrics**: Engine evaluasi menghitung alignment sequence (Needleman-Wunsch / Levenshtein / CTC Alignment) yang menghasilkan PER, CER, WER, dan inferensi latency.
4. **Session Navigation Lock**: `PageView` physics di-lock ke `NeverScrollableScrollPhysics` dan navigasi luar dicegat menggunakan `PopScope` (konfirmasi dialog pembatalan sesi).
5. **Audio Cache Lifecycle**: File rekaman disimpan di local app cache directory dan otomatis dibersihkan (retensi sementara maksimal 3 hari untuk fitur putar ulang latihan).

## Consequences
- State manajemen mushaf memisahkan state navigasi halaman dengan state aktif sesi evaluasi (`PageReadingState` / `PageRecitationSession`).
- Dibutuhkan pipeline mapper dari word location ("2:48:1") ke token teks untuk visualisasi live highlight di 15 baris teks mushaf.
