# FastAPI Realtime Integration Design

## Goal

Connect Android Flutter app to Sobat Ngaji FastAPI through an HTTPS tunnel. Use HTTP for
authentication, session creation, one-shot audio upload, evaluation request, and result fetch.
Use WebSocket as primary evaluation status transport, with bounded HTTP polling as fallback.

## Runtime Configuration

Backend URL is supplied at build/run time and must include `/v1`:

```bash
flutter run \
  --dart-define=API_BASE_URL="$TUNNEL_URL/v1" \
  --dart-define=SOBAT_NGAJI_AUTH_BYPASS=false \
  --dart-define=SOBAT_NGAJI_MOCK_DATA=false
```

No Supabase service-role key, database URL, password, or fixed tunnel URL is stored in Flutter.
Access and refresh tokens remain in platform secure storage.

## Architecture

The existing feature-first boundaries remain:

- `ApiClient`: base URL, bearer header, timeout, standard API error mapping.
- `AuthRepository`: backend signup/login/refresh/logout and secure session persistence.
- `RecordingRepository`: practice session creation and orchestration boundary.
- `AudioRecorderService`: temporary Android M4A/AAC recording.
- `AudioUploadService`: multipart upload after recording stops.
- `EvaluationRequestService`: starts asynchronous ONNX evaluation.
- `RealtimeRecordingService`: receives server status events.
- `EvaluationService`: retrieves final result payload.
- `RecordingController`: owns the state machine; widgets only send user intent and render state.

No new UI style or navigation structure is introduced.

## Data Flow

1. User logs in through FastAPI/Supabase Auth and tokens are saved securely.
2. App loads a practice item and creates a backend practice session.
3. App opens the session WebSocket using the returned URL and realtime token.
4. App records audio to a temporary local M4A file.
5. User stops recording. App uploads the complete file as multipart data.
6. Backend returns `audioId`; app requests evaluation using that ID.
7. App stores `resultId`, then waits for `evaluation.completed` or `evaluation.failed`.
8. On completion, app retrieves `GET /evaluation-results/{resultId}` and opens result screen.
9. Temporary local audio is deleted after upload and evaluation request are accepted.
10. Backend deletes its temporary audio after evaluation succeeds or fails.

Retry after a final result always starts a new recording. Audio playback of user recordings is
not exposed.

## Realtime and Polling

WebSocket is primary. Supported server events are:

- `audio.uploaded`
- `evaluation.queued`
- `evaluation.processing`
- `evaluation.completed`
- `evaluation.failed`

The client reconnects at most three times with exponential backoff. A disconnect does not mark
an evaluation failed when a valid `resultId` already exists. Instead, the controller polls the
result endpoint every two seconds for up to 120 seconds. Polling stops on `completed`, `failed`,
screen disposal, retry, or cancellation.

Duplicate WebSocket and polling completion events are idempotent. The first terminal state wins.

## State Machine

```text
idle
  -> permissionRequired
  -> recording
  -> paused
  -> uploading
  -> processing
  -> completed
  -> failed
```

Rules:

- Recording requires microphone permission and an authenticated backend session.
- Minimum duration is one second; maximum duration is 120 seconds.
- Upload progress only mutates `uploading` state.
- `processing` requires a non-empty `resultId`.
- WebSocket disconnect before `resultId` is retryable session failure.
- WebSocket disconnect after `resultId` activates polling fallback.
- Retry from upload failure may reuse the still-local file.
- Retry after evaluation begins or finishes creates a new recording.

## Audio Lifecycle

- Local recording exists only while recording, upload, or retryable upload failure is active.
- Successful upload plus accepted evaluation request deletes the local file.
- Cancel/reset/dispose deletes any local file that is no longer needed for an explicit retry.
- Failed upload retains the local file only while the recording screen remains active.
- User audio is never added to Hive, app assets, media gallery, logs, or analytics.
- Reference qari audio remains independently playable and permanent.

## Error Handling

- `401`: attempt one token refresh and retry the original request once; otherwise clear session
  and route to login.
- `429`: show rate-limit message and honor `Retry-After`; do not loop automatically.
- Upload/network failure: retain local file and offer retry upload or new recording.
- `audio_unprocessable`: delete local file and require a new recording.
- Evaluation timeout: stop waiting, preserve `resultId` for a manual status retry, and never
  re-upload consumed audio.
- Tunnel unavailable: show connection error without exposing host, token, or stack trace.
- API error logs may contain request ID and error code, but never bearer tokens or audio bytes.

## Android and Tunnel Behavior

Production-like demo uses an HTTPS tunnel, so Android cleartext traffic is unnecessary for that
run. Local cleartext support may remain development-only. WebSocket URLs returned as loopback are
rewritten to the configured tunnel host while preserving the session path and token. HTTPS maps
to WSS.

## Testing

Unit tests cover:

- API base URL and WSS tunnel rewriting.
- auth header and refresh-once behavior.
- multipart metadata and response mapping.
- WebSocket event parsing and duplicate terminal events.
- disconnect before and after `resultId`.
- polling fallback success, failure, and timeout.
- local audio deletion and upload-retry retention.
- recording state transitions.

Integration/widget tests cover:

- login to practice flow with mocks disabled through provider overrides.
- stop recording -> upload -> queued -> processing -> completed -> result navigation.
- WebSocket disconnect -> polling -> completed.
- upload failure -> retry upload.
- evaluation failure -> new recording.

Manual Android acceptance uses the real tunnel and `adit` account. Evidence must show login,
session creation, upload, ONNX processing, persisted result, WebSocket status, fallback behavior,
and absence of user audio after completion without displaying credentials or tokens.

## Out of Scope

- Streaming chunks during recording.
- Live phoneme correction while the user is speaking.
- User recording playback or history.
- Supabase keys or direct Supabase database access from Flutter.
- Background evaluation after the recording screen is permanently closed.
