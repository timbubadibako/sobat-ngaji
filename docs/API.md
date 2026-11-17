# API Contract

## Principles
- API mendukung flow latihan: materi, recording, evaluation, insight, profile.
- Response harus stabil dan mudah dimapping ke immutable model.
- Error harus punya code yang bisa dipetakan ke user-friendly message.

## Error Shape
```json
{
  "error": {
    "code": "microphone_audio_invalid",
    "message": "Uploaded audio cannot be processed.",
    "requestId": "req_123"
  }
}
```

## Auth
### `POST /auth/login`
Request:
```json
{
  "email": "user@example.com",
  "password": "secret"
}
```

Response:
```json
{
  "accessToken": "token",
  "refreshToken": "refresh",
  "user": {
    "id": "user_001",
    "name": "Alya"
  }
}
```

## Practice Items
### `GET /practice-items`
Response:
```json
{
  "items": [
    {
      "id": "item_001",
      "surahName": "Ad-Dhuha",
      "ayahNumber": 1,
      "arabicText": "والضحى",
      "latinHint": "wad-duha",
      "referenceAudioUrl": "https://example.com/audio/ad-dhuha-1.mp3",
      "difficulty": "beginner"
    }
  ]
}
```

## Practice Session
### `POST /practice-sessions`
Request:
```json
{
  "practiceItemId": "item_001"
}
```

Response:
```json
{
  "id": "session_001",
  "practiceItemId": "item_001",
  "status": "started"
}
```

## Audio Upload
### `POST /practice-sessions/{sessionId}/audio`
Response:
```json
{
  "audioUrl": "https://example.com/private/session_001.m4a"
}
```

## Evaluation (Single Ayah)
### `POST /practice-sessions/{sessionId}/evaluate`
Request:
```json
{
  "audioUrl": "https://example.com/private/session_001.m4a"
}
```

Response:
```json
{
  "resultId": "result_001",
  "matchScore": 82,
  "confidenceLevel": "medium",
  "summary": "Bacaanmu cukup stabil. AI masih menemukan pola yang perlu dilatih pada huruf ض.",
  "recommendation": "Ulangi frasa pendek dengan fokus pada makhraj ض.",
  "highlights": [
    {
      "segment": "والضحى",
      "status": "needs_check",
      "note": "Perlu dicek pada pelafalan ض."
    }
  ],
  "letterInsights": [
    {
      "letter": "ض",
      "masteryScore": 42,
      "mistakeCount": 3
    }
  ]
}
```

## Page Recitation Sessions (Full Page 15-Baris)
Sesi pembacaan satu halaman penuh dievaluasi secara on-device (local-first) oleh engine Zipformer + LocalEvaluationService di HP. Begitu pembacaan selesai, HP mengirimkan payload ringkasan ke backend untuk dicatat ke database terpusat, mengupdate streak harian di Home, dan memperbarui grafik penguasaan huruf di Insight.

### `POST /page-sessions`
Memulai sesi pembacaan halaman baru.

Request:
```json
{
  "pageNumber": 1,
  "device": {
    "platform": "android",
    "model": "Pixel 7",
    "appVersion": "1.0.0"
  }
}
```

Response (201 Created):
```json
{
  "id": "page_session_001",
  "pageNumber": 1,
  "status": "started",
  "startedAt": "2026-10-31T08:00:00Z"
}
```

### `POST /page-sessions/{sessionId}/summary`
Mengirim ringkasan hasil tilawah halaman penuh dari engine lokal ke server.

Request:
```json
{
  "pageNumber": 1,
  "elapsedSeconds": 94,
  "compositeScore": 88,
  "coveragePercent": 100,
  "metrics": {
    "cer": 0.04,
    "per": 0.05,
    "wer": 0.06,
    "latencyMs": 110,
    "totalReferencePhonemes": 210,
    "substitutedPhonemes": 3,
    "deletedPhonemes": 1,
    "insertedPhonemes": 2
  },
  "failedWords": [
    {
      "location": "1:2:1",
      "textUthmani": "ٱلْحَمْدُ",
      "status": "makhrajError",
      "targetPhonemes": "alhamdu",
      "detectedPhonemes": "alxomdu",
      "weakLetter": "ح",
      "similarity": 54.0,
      "note": "Makhraj huruf ح kurang bersih, terdengar seperti خ."
    }
  ]
}
```

Response (200 OK):
```json
{
  "sessionId": "page_session_001",
  "status": "completed",
  "compositeScore": 88,
  "streak": 5,
  "totalRecitationMinutesToday": 14,
  "newWeakLettersCount": 1,
  "completedAt": "2026-10-31T08:01:34Z"
}
```

### `GET /page-sessions/{sessionId}`
Mengambil detail riwayat sesi halaman tertentu.

Response (200 OK):
```json
{
  "id": "page_session_001",
  "pageNumber": 1,
  "status": "completed",
  "elapsedSeconds": 94,
  "compositeScore": 88,
  "coveragePercent": 100,
  "metrics": {
    "cer": 0.04,
    "per": 0.05,
    "wer": 0.06,
    "latencyMs": 110
  },
  "failedWords": [
    {
      "location": "1:2:1",
      "textUthmani": "ٱلْحَمْدُ",
      "status": "makhrajError",
      "targetPhonemes": "alhamdu",
      "detectedPhonemes": "alxomdu",
      "weakLetter": "ح"
    }
  ],
  "startedAt": "2026-10-31T08:00:00Z",
  "completedAt": "2026-10-31T08:01:34Z"
}
```

## WebSocket
### Endpoint
```text
wss://api.sobat-ngaji.app/realtime/practice-sessions/{sessionId}
```

### Client Events
```json
{
  "type": "recording.started",
  "sessionId": "session_001"
}
```

```json
{
  "type": "recording.stopped",
  "sessionId": "session_001",
  "audioUrl": "https://example.com/private/session_001.m4a"
}
```

### Server Events
```json
{
  "type": "audio.uploading",
  "sessionId": "session_001",
  "progress": 42
}
```

```json
{
  "type": "evaluation.processing",
  "sessionId": "session_001",
  "message": "AI sedang mencocokkan bacaan dengan referensi."
}
```

```json
{
  "type": "evaluation.completed",
  "sessionId": "session_001",
  "resultId": "result_001"
}
```

```json
{
  "type": "evaluation.failed",
  "sessionId": "session_001",
  "errorCode": "audio_unprocessable"
}
```

## Home & Dashboard
### `GET /home`
Mengambil ringkasan dashboard terintegrasi (mengagregasi latihan per-ayat dan tilawah halaman penuh).

Response (200 OK):
```json
{
  "dailyQira": {
    "id": "daily_item_001",
    "practiceItemId": "item_001",
    "surahName": "Ad-Dhuha",
    "ayahLabel": "Ayat 1-3",
    "arabicText": "وَٱلضُّحَىٰ",
    "translation": "Demi waktu dhuha",
    "reciter": "Syaikh Al-Husary",
    "estimatedMinutes": 3,
    "focus": "Makhraj huruf ض"
  },
  "greeting": {
    "title": "Assalamu'alaikum, Alya",
    "message": "AI menemukan progresmu naik pelan-pelan. Fokus hari ini makhraj huruf ض."
  },
  "weeklySnapshot": {
    "sessionsDone": 5,
    "sessionsTarget": 7,
    "averageMatch": 85,
    "streakDays": 4,
    "totalMinutes": 32
  },
  "continuePractice": {
    "type": "page",
    "targetId": "page_1",
    "title": "Halaman 1 • Al-Fatihah",
    "subtitle": "Terakhir dibaca 2 jam lalu (Skor: 88)"
  },
  "recommendation": {
    "title": "Latihan Huruf ض",
    "reason": "AI mendeteksi 3 kesalahan makhraj pada tilawah halaman 1."
  }
}
```

## Insight
### `GET /insights/weekly`
Mengambil ringkasan analitik mingguan terpadu (mencakup data dari evaluasi ayat & tilawah mushaf).

Response (200 OK):
```json
{
  "weeklyScore": 82,
  "improvement": 9,
  "focusLetter": "ض",
  "summary": "Performa meningkat minggu ini, namun huruf ض dan ح masih sering perlu diulang.",
  "trend": [
    { "day": "Sen", "score": 75 },
    { "day": "Sel", "score": 80 },
    { "day": "Rab", "score": 88 }
  ],
  "letterMastery": [
    { "letter": "ا", "score": 95, "status": "mastered" },
    { "letter": "ح", "score": 54, "status": "needs_practice" },
    { "letter": "ض", "score": 42, "status": "needs_practice" }
  ]
}
```
