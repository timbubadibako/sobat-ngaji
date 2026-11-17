# API Sequence

Dokumen ini menjelaskan urutan API dan WebSocket agar implementasi tidak salah urutan.

## Authentication Sequence
```text
Open App
↓
Read Secure Token
↓
GET /auth/me or restore session
↓
Authenticated?
├── Yes → App Shell
└── No → Login
```

## Practice List Sequence
```text
Open Practice
↓
GET /practice-items
↓
Map response to PracticeItem
↓
Render loading / empty / success / error
```

## Recording Sequence
```text
Tap Record
↓
Request Microphone Permission
↓
POST /practice-sessions
↓
Open WebSocket:
wss://api.sobat-ngaji.app/realtime/practice-sessions/{sessionId}
↓
Send recording.started
↓
Start local audio recorder
↓
Stop recorder
↓
Upload audio:
POST /practice-sessions/{sessionId}/audio
↓
Send recording.stopped
↓
Wait server events
```

## Evaluation Sequence
```text
Server emits audio.uploading
↓
Server emits audio.uploaded
↓
POST /practice-sessions/{sessionId}/evaluate
↓
Server emits evaluation.processing
↓
Server emits evaluation.completed
↓
GET result if needed
↓
Render EvaluationResult
```

## Failed Evaluation Sequence
```text
evaluation.failed
↓
Map errorCode to AppFailure
↓
Render retryable ErrorState
↓
User taps Retry
↓
Restart Recording Sequence
```

## Insight Update Sequence
```text
evaluation.completed (Single Ayah atau Full Page)
↓
Persist evaluation result / page session summary ke DB
↓
Update letter_mastery & weak_letters
↓
Update weekly_report & streak_days
↓
GET /insights/weekly & GET /home
↓
Render UI terupdate otomatis
```

## Full-Page Recitation Sequence (Alur B - Local-First & Cloud-Sync)
```text
Buka Halaman Mushaf (1-604)
↓
Inisialisasi Model Zipformer Lokal & Dictionary Fonem di HP
↓
User Tap "Mulai Latihan" di Floating Dock
↓
POST /page-sessions (opsional jika online; jika offline simpan id sesi lokal)
↓
HP Mulai Audio Recorder (16kHz PCM WAV)
↓
Streaming Audio Chunk → Engine Zipformer Lokal HP (Isolate)
↓
Kursor Biru Safir Bergerak Realtime (Sliding Window 8 Kata)
↓
Pewarnaan Kata Instan (Hijau / Kuning / Merah)
↓
User Selesai 1 Halaman / Tap "Berhenti"
↓
Hitung Metrik (CER, PER, WER, Latensi, Skor Komposit)
↓
Tampilkan PageRecitationSummarySheet di Layar
↓
Background Sync:
POST /page-sessions/{sessionId}/summary
(Kirim skor, durasi, dan array kata salah / failedWords)
↓
Backend Update DB (Streak +1, Menit Ngaji +, Weak Letters Update)
↓
Invalidate homeController & insightController
↓
User Tutup Summary Sheet:
Highlight Kata Tetap Bertahan di Teks Mushaf untuk Diinspeksi
```

## Rule
Widget tidak boleh memanggil API atau WebSocket langsung. Urutan ini dijalankan melalui controller, repository, dan service.


