# FastAPI Realtime Integration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Connect Android Flutter app to real FastAPI auth, recording upload, WebSocket evaluation status, polling fallback, and persisted result retrieval through a configurable HTTPS tunnel.

**Architecture:** Keep existing feature-first Riverpod and repository boundaries. HTTP owns commands and result reads; WebSocket is primary status transport; a bounded poller takes over only after a result ID exists and realtime disconnects. User audio remains temporary on both client and server.

**Tech Stack:** Flutter, Dart, Riverpod, Dio, web_socket_channel, record, flutter_secure_storage, GoRouter, flutter_test, mocktail.

---

## File Map

- Modify `lib/core/network/api_client.dart`: authenticated Dio client and refresh-once interceptor.
- Modify `lib/features/auth/data/datasources/auth_remote_data_source.dart`: refresh request mapping.
- Modify `lib/features/auth/data/repositories/auth_repository_impl.dart`: atomic refreshed-session persistence.
- Create `lib/features/evaluation/data/services/evaluation_status_service.dart`: bounded result polling.
- Modify `lib/features/recording/data/services/realtime_recording_service.dart`: WSS tunnel rewriting and reconnect semantics.
- Modify `lib/features/recording/data/repositories/recording_repository_impl.dart`: submit result metadata and audio deletion boundary.
- Modify `lib/features/recording/domain/repositories/recording_repository.dart`: polling and cleanup contracts.
- Modify `lib/features/recording/domain/entities/recording_state.dart`: explicit fallback and terminal metadata.
- Modify `lib/features/recording/presentation/controllers/recording_controller.dart`: deterministic orchestration.
- Modify `lib/features/recording/presentation/screens/recording_screen.dart`: automatic result navigation and lifecycle cleanup.
- Add focused tests under `test/core/network`, `test/features/evaluation`, and `test/features/recording`.

### Task 1: Authenticated HTTP Transport

**Files:**
- Modify: `lib/core/network/api_client.dart`
- Modify: `lib/features/auth/data/datasources/auth_remote_data_source.dart`
- Modify: `lib/features/auth/data/repositories/auth_repository_impl.dart`
- Test: `test/core/network/api_client_test.dart`

- [ ] **Step 1: Write failing transport tests**

Cover bearer injection, public auth exclusion, one refresh for concurrent/initial `401`, original
request replay, refreshed token persistence, and refresh failure clearing `auth_session`.

```dart
test('replays one unauthorized request with refreshed access token', () async {
  final response = await client.get<Map<String, dynamic>>('/home');
  expect(response.statusCode, 200);
  expect(refreshRequests, 1);
  expect(replayedAuthorization, 'Bearer access_new');
});
```

- [ ] **Step 2: Run test and confirm red state**

Run: `rtk flutter test test/core/network/api_client_test.dart`
Expected: failure because refresh handling is absent.

- [ ] **Step 3: Implement refresh-once interceptor**

Use a separate bare Dio instance for `/auth/refresh`, read `refreshToken` from secure storage,
persist the complete returned `AuthSession`, mark retried requests with an extra flag, and replay
at most once. Never print tokens.

- [ ] **Step 4: Verify and commit transport**

Run: `rtk flutter test test/core/network/api_client_test.dart`
Expected: all tests pass.

Commit: `git commit -m "feat(auth): refresh expired backend sessions"`

### Task 2: Realtime URL and Event Contract

**Files:**
- Modify: `lib/features/recording/data/services/realtime_recording_service.dart`
- Test: `test/features/recording/data/realtime_recording_service_test.dart`

- [ ] **Step 1: Extend failing realtime tests**

```dart
test('rewrites loopback websocket to configured HTTPS tunnel', () {
  final uri = buildRealtimeUri(
    apiBaseUrl: 'https://demo.example/v1',
    realtimeUrl: 'ws://127.0.0.1:8000/v1/realtime/practice-sessions/s_1',
    token: 'rt_1',
  );
  expect(uri.toString(), contains('wss://demo.example/v1/realtime/'));
  expect(uri.queryParameters['token'], 'rt_1');
});
```

Also test nested payloads returned as `{type, data: {resultId, message}}`, malformed events,
and reconnect exhaustion.

- [ ] **Step 2: Run test and confirm red state**

Run: `rtk flutter test test/features/recording/data/realtime_recording_service_test.dart`
Expected: nested payload/result ID and public URI helper cases fail.

- [ ] **Step 3: Implement stable WSS mapping and parser**

Preserve `/v1/realtime/practice-sessions/{id}`, replace loopback host and port with tunnel host,
map HTTPS to WSS, append realtime token, and parse result ID/message from root or `data`.

- [ ] **Step 4: Verify and commit realtime adapter**

Run: `rtk flutter test test/features/recording/data/realtime_recording_service_test.dart`
Expected: all tests pass.

Commit: `git commit -m "feat(recording): harden realtime tunnel transport"`

### Task 3: Bounded Evaluation Polling

**Files:**
- Create: `lib/features/evaluation/data/services/evaluation_status_service.dart`
- Test: `test/features/evaluation/data/services/evaluation_status_service_test.dart`

- [ ] **Step 1: Write failing polling tests**

```dart
test('returns when queued result becomes completed', () async {
  final status = await service.waitForTerminal('result_1');
  expect(status.status, 'completed');
  expect(status.resultId, 'result_1');
});
```

Cover queued-to-completed, failed, timeout after configured attempts, cancellation, and API error.
Inject delay and attempt count so tests do not wait in real time.

- [ ] **Step 2: Run test and confirm red state**

Run: `rtk flutter test test/features/evaluation/data/services/evaluation_status_service_test.dart`
Expected: failure because service does not exist.

- [ ] **Step 3: Implement poller**

Read `GET /evaluation-results/{resultId}` every two seconds in production, accept both wrapped
and direct result shapes, stop on `completed` or `failed`, and expose cancellation through a
generation/token callback rather than retaining screen context.

- [ ] **Step 4: Verify and commit polling**

Run: `rtk flutter test test/features/evaluation/data/services/evaluation_status_service_test.dart`
Expected: all tests pass.

Commit: `git commit -m "feat(evaluation): add bounded status polling"`

### Task 4: Audio Lifecycle and Submission Boundary

**Files:**
- Modify: `lib/features/recording/domain/repositories/recording_repository.dart`
- Modify: `lib/features/recording/data/repositories/recording_repository_impl.dart`
- Test: `test/features/recording/data/recording_repository_impl_test.dart`

- [ ] **Step 1: Write failing lifecycle tests**

Test upload metadata, returned `resultId`, deletion after accepted evaluation, retention after
upload failure, cleanup on explicit discard, and rejection of empty upload/evaluation IDs.

```dart
test('deletes local audio after evaluation request is accepted', () async {
  final resultId = await repository.submitRecording(
    sessionId: 'session_1',
    filePath: audio.path,
    durationMs: 2400,
  );
  expect(resultId, 'result_1');
  expect(await audio.exists(), isFalse);
});
```

- [ ] **Step 2: Run test and confirm red state**

Run: `rtk flutter test test/features/recording/data/recording_repository_impl_test.dart`
Expected: invalid ID and explicit cleanup cases fail.

- [ ] **Step 3: Implement lifecycle rules**

Add `discardLocalRecording(path)`, validate backend IDs, delete only after evaluation request
acceptance, retain only retryable upload failures, and make deletion path-safe/idempotent.

- [ ] **Step 4: Verify and commit repository lifecycle**

Run: `rtk flutter test test/features/recording/data/recording_repository_impl_test.dart`
Expected: all tests pass.

Commit: `git commit -m "feat(recording): enforce temporary audio lifecycle"`

### Task 5: Controller Fallback and Result Navigation

**Files:**
- Modify: `lib/features/recording/domain/entities/recording_state.dart`
- Modify: `lib/features/recording/presentation/controllers/recording_controller.dart`
- Modify: `lib/features/recording/presentation/screens/recording_screen.dart`
- Test: `test/features/recording/presentation/recording_controller_test.dart`
- Test: `test/features/recording/presentation/recording_screen_test.dart`

- [ ] **Step 1: Write failing controller and widget tests**

Cover WebSocket completion, disconnect before result ID, disconnect after result ID activating
polling, duplicate completion, timeout, cancel cleanup, reset cleanup, and exactly-once route to
`/evaluation/{resultId}`.

```dart
test('realtime disconnect after submit falls back to polling', () async {
  await controller.stop();
  realtime.addError(StateError('disconnected'));
  await pumpEventQueue();
  expect(container.read(recordingControllerProvider).status,
      RecordingStatus.completed);
});
```

- [ ] **Step 2: Run tests and confirm red state**

Run: `rtk flutter test test/features/recording/presentation`
Expected: fallback and automatic navigation cases fail.

- [ ] **Step 3: Implement deterministic orchestration**

Store result ID immediately after submission, ignore stale/duplicate terminal events, switch to
polling only after WebSocket failure with a result ID, cancel timers/subscriptions on reset and
dispose, delete abandoned files, and navigate once when state reaches completed.

- [ ] **Step 4: Verify and commit orchestration**

Run: `rtk flutter test test/features/recording/presentation`
Expected: all tests pass.

Commit: `git commit -m "feat(recording): complete realtime evaluation flow"`

### Task 6: Full Verification and Android Evidence

**Files:**
- Modify: `README.md`
- Create: `docs/FASTAPI_ANDROID_INTEGRATION.md`

- [ ] **Step 1: Run generated-code and static checks**

Run: `rtk dart format --output=none --set-exit-if-changed lib test`
Expected: no formatting differences.

Run: `rtk flutter analyze`
Expected: no issues.

- [ ] **Step 2: Run complete Flutter test suite**

Run: `rtk flutter test`
Expected: all tests pass.

- [ ] **Step 3: Verify backend contract**

Run backend `make backend`, expose it through HTTPS tunnel, and check `/v1/readiness`, `/docs`,
login, session creation, WSS connection, multipart upload, evaluation, and result retrieval.

- [ ] **Step 4: Run Android physical-device acceptance**

```bash
flutter run \
  --dart-define=API_BASE_URL="$TUNNEL_URL/v1" \
  --dart-define=SOBAT_NGAJI_AUTH_BYPASS=false \
  --dart-define=SOBAT_NGAJI_MOCK_DATA=false
```

Verify account `adit`, one correct sample, one retry, WebSocket status, fallback polling by
interrupting WSS once, result persistence, and absence of user audio after completion.

- [ ] **Step 5: Record evidence and commit docs**

Document request/result IDs in redacted form, device/Android version, tunnel type, observed
events, scores, cleanup proof, known limitations, and exact run command without credentials.

Commit: `git commit -m "docs: record Android backend integration"`
