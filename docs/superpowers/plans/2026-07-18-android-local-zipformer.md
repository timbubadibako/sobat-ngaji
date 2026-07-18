# Android Local Zipformer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add verified downloadable INT8 Zipformer inference on Android, prefer it when ready, and retain the existing cloud recording path as an automatic fallback.

**Architecture:** A model manager owns resumable installation and activation, while a Sherpa ONNX adapter owns the recognizer and attempt-scoped streams. A hybrid coordinator selects local or cloud per attempt and exposes the existing recording event vocabulary. Deterministic evaluation is ported to Dart and checked against Python-generated golden fixtures before local results can become canonical in the UI.

**Tech Stack:** Flutter 3, Dart, Riverpod, Dio, sherpa_onnx, Android NDK runtime, FastAPI, Python golden fixtures, flutter_test

---

## File Structure

- Create `lib/features/local_asr/domain/local_model_state.dart`: immutable installation/runtime state and engine enums.
- Create `lib/features/local_asr/domain/local_asr_result.dart`: partial/final phoneme and local evaluation contracts.
- Create `lib/features/local_asr/data/model_manifest.dart`: strict manifest parsing and compatibility checks.
- Create `lib/features/local_asr/data/local_model_store.dart`: paths, persisted progress, checksum verification, and atomic activation.
- Create `lib/features/local_asr/data/model_download_service.dart`: resumable Dio range downloads.
- Create `lib/features/local_asr/data/zipformer_local_service.dart`: Sherpa recognizer lifecycle and attempt streams.
- Create `lib/features/local_asr/data/local_evaluation_service.dart`: deterministic phoneme evaluation.
- Create `lib/features/local_asr/data/hybrid_inference_coordinator.dart`: per-attempt local/cloud selection and fallback.
- Create `lib/features/local_asr/presentation/local_model_controller.dart`: Riverpod model state and background installation.
- Create `assets/local_asr/model_manifest.json`: versioned INT8 artifact metadata.
- Create `tool/generate_evaluation_goldens.py`: generate compatibility fixtures from Python.
- Modify `lib/features/recording/data/repositories/recording_repository_impl.dart`: delegate attempt inference to the coordinator.
- Modify `lib/features/recording/domain/entities/recording_state.dart`: expose selected engine and model readiness.
- Modify `lib/features/practice/presentation/screens/practice_detail_screen.dart`: start non-blocking model preparation.
- Modify `lib/features/recording/presentation/screens/recording_screen.dart`: show local/cloud readiness labels.

### Task 1: Add Sherpa ONNX Android Runtime

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/build.gradle.kts`
- Create: `test/features/local_asr/data/zipformer_local_service_test.dart`

- [ ] **Step 1: Add a failing adapter contract test**

Create a test using an injected fake native recognizer and assert that one loaded recognizer creates a fresh stream for every attempt, accepts 16 kHz float samples, and finalizes without disposing the recognizer.

```dart
test('reuses recognizer and creates one stream per attempt', () async {
  final native = FakeZipformerNative();
  final service = ZipformerLocalService(native: native);
  await service.load(modelPath: 'model.onnx', tokensPath: 'tokens.txt');
  await service.startAttempt();
  await service.finishAttempt();
  await service.startAttempt();
  expect(native.recognizerLoads, 1);
  expect(native.streamCreates, 2);
});
```

- [ ] **Step 2: Run the test and verify the missing adapter failure**

Run: `rtk flutter test test/features/local_asr/data/zipformer_local_service_test.dart`

Expected: FAIL because `ZipformerLocalService` does not exist.

- [ ] **Step 3: Add the supported Sherpa ONNX Flutter package and Android ABI configuration**

Run: `rtk flutter pub add sherpa_onnx`

Configure `arm64-v8a` as the initial release ABI while retaining debug compatibility with the development device. Do not package the model in `flutter.assets`.

- [ ] **Step 4: Implement the adapter boundary and native Sherpa implementation**

The adapter must configure online Zipformer2 CTC with `sampleRate: 16000`, `featureDim: 80`, `decodingMethod: 'greedy_search'`, and `numThreads: 2`. PCM16 chunks are converted to normalized float samples before `acceptWaveform`.

- [ ] **Step 5: Verify analyzer, unit test, and Android debug build**

Run: `rtk flutter analyze`

Run: `rtk flutter test test/features/local_asr/data/zipformer_local_service_test.dart`

Run: `rtk proxy /opt/flutter/bin/flutter build apk --debug`

Expected: all commands exit 0 and the APK contains native Sherpa libraries but no model artifact.

### Task 2: Implement Verified Resumable Model Installation

**Files:**
- Create: `lib/features/local_asr/data/model_manifest.dart`
- Create: `lib/features/local_asr/data/local_model_store.dart`
- Create: `lib/features/local_asr/data/model_download_service.dart`
- Create: `lib/features/local_asr/domain/local_model_state.dart`
- Create: `assets/local_asr/model_manifest.json`
- Test: `test/features/local_asr/data/model_download_service_test.dart`
- Modify: `pubspec.yaml`

- [ ] **Step 1: Write failing tests for manifest validation and resumed download**

Cover a valid manifest, incompatible runtime version, continuation from an existing `.part` file, checksum rejection, and atomic activation only after both model and tokens pass verification.

```dart
expect(await store.activeModel(), isNull);
await downloader.install(manifest);
expect(await store.activeModel(), isNotNull);
expect(fakeHttp.rangeStart, existingPartLength);
```

- [ ] **Step 2: Run tests and confirm missing implementation failures**

Run: `rtk flutter test test/features/local_asr/data/model_download_service_test.dart`

Expected: FAIL because model installation classes do not exist.

- [ ] **Step 3: Create the checked-in manifest from actual repository artifacts**

Use the exact byte sizes and SHA-256 values from:

```text
external/zipformer_p-quran/quran_phoneme_zipformer.int8.onnx
external/zipformer_p-quran/tokens.txt
```

The download URL must be supplied through build configuration rather than pointing at a developer filesystem path.

- [ ] **Step 4: Implement installation state and resumable downloads**

Persist `notInstalled`, `downloading(progress)`, `verifying`, `ready(version)`, and `failed(message)` states. Use Dio range requests, `.part` files, SHA-256 streaming verification, and rename into a versioned active directory only after validation.

- [ ] **Step 5: Run focused tests and analyzer**

Run: `rtk flutter test test/features/local_asr/data/model_download_service_test.dart`

Run: `rtk flutter analyze`

Expected: all tests pass and no analyzer diagnostics are emitted.

### Task 3: Port Deterministic Evaluation With Python Goldens

**Files:**
- Create: `tool/generate_evaluation_goldens.py`
- Create: `test/fixtures/local_asr/evaluation_goldens.json`
- Create: `lib/features/local_asr/data/local_evaluation_service.dart`
- Create: `lib/features/local_asr/domain/local_asr_result.dart`
- Test: `test/features/local_asr/data/local_evaluation_service_test.dart`

- [ ] **Step 1: Generate fixed golden cases from Python**

The script imports `evaluate_prediction` from `web.services.evaluation_service` and serializes target, prediction, normalized prediction, similarity, exact match, differences, retry metadata, and tajwid feedback. Include exact, substitution, insertion, deletion, long/short vowel, close Arabic articulation, first-attempt-wrong/second-correct, and second-attempt-worse cases.

- [ ] **Step 2: Write a failing Dart parity test**

```dart
for (final fixture in fixtures) {
  final actual = evaluator.evaluate(fixture.target, fixture.prediction);
  expect(actual.toJson(), fixture.expected);
}
```

- [ ] **Step 3: Run the parity test and verify failure**

Run: `rtk flutter test test/features/local_asr/data/local_evaluation_service_test.dart`

Expected: FAIL because the Dart evaluator does not exist.

- [ ] **Step 4: Port normalization, alignment, retry selection, compact differences, and rule identifiers**

Keep presentation strings outside the alignment algorithm. Tajwid rules produce stable identifiers and structured expected/heard values so cloud and local UI mapping remain identical.

- [ ] **Step 5: Run Python and Dart compatibility tests**

Run: `rtk pytest tests/test_repeat_aware_retry.py`

Run: `rtk flutter test test/features/local_asr/data/local_evaluation_service_test.dart`

Expected: Python regression tests pass and every Dart golden matches.

### Task 4: Add Local Model Controller And Background Preparation

**Files:**
- Create: `lib/features/local_asr/presentation/local_model_controller.dart`
- Modify: `lib/features/practice/presentation/screens/practice_detail_screen.dart`
- Modify: `lib/features/recording/domain/entities/recording_state.dart`
- Test: `test/features/local_asr/presentation/local_model_controller_test.dart`

- [ ] **Step 1: Write controller tests for cloud-first background installation**

Assert that entering Practice Detail starts installation without blocking navigation, reports progress, loads the recognizer after verification, and leaves cloud available after installation failure.

- [ ] **Step 2: Run tests and verify missing controller failure**

Run: `rtk flutter test test/features/local_asr/presentation/local_model_controller_test.dart`

Expected: FAIL because `localModelControllerProvider` does not exist.

- [ ] **Step 3: Implement the Riverpod controller**

Expose immutable installation and runtime readiness. Deduplicate concurrent `prepare()` calls and load the recognizer off the UI isolate/native worker. Dispose native resources only when the provider/application lifecycle ends.

- [ ] **Step 4: Trigger preparation from Practice Detail**

Start model preparation in a post-frame callback alongside microphone/cloud preflight. Do not await it before enabling the existing cloud-backed recording route.

- [ ] **Step 5: Run controller, practice screen, and analyzer checks**

Run: `rtk flutter test test/features/local_asr/presentation/local_model_controller_test.dart test/features/practice/presentation/screens/practice_screen_test.dart`

Run: `rtk flutter analyze`

Expected: tests pass and Practice Detail remains navigable while downloading.

### Task 5: Implement Attempt-Scoped Hybrid Engine Selection

**Files:**
- Create: `lib/features/local_asr/data/hybrid_inference_coordinator.dart`
- Modify: `lib/features/recording/domain/repositories/recording_repository.dart`
- Modify: `lib/features/recording/data/repositories/recording_repository_impl.dart`
- Modify: `lib/features/recording/presentation/controllers/recording_controller.dart`
- Test: `test/features/local_asr/data/hybrid_inference_coordinator_test.dart`
- Test: `test/features/recording/presentation/recording_controller_test.dart`

- [ ] **Step 1: Write failing engine selection tests**

Cover local-ready selection, cloud selection while downloading, local startup failure to cloud, local mid-stream failure to cloud fallback using the recorded WAV, offline local operation, and offline-without-model rejection. Assert exactly one completed attempt for fallback.

- [ ] **Step 2: Run focused tests and verify failure**

Run: `rtk flutter test test/features/local_asr/data/hybrid_inference_coordinator_test.dart`

Expected: FAIL because the coordinator does not exist.

- [ ] **Step 3: Implement immutable per-attempt engine ownership**

Choose the engine once at attempt start. Local partial predictions map into existing alignment events. If local fails before completion, finalize the WAV and submit it through cloud without adding a second attempt. Never stream the same live microphone chunks concurrently to both engines.

- [ ] **Step 4: Integrate the coordinator behind RecordingRepository**

Preserve the current controller API for hold, release, cancel, retry, Previous, and Next. Add engine/model metadata to the completed attempt and retain the previous evaluation until a new valid result arrives.

- [ ] **Step 5: Run recording regressions**

Run: `rtk flutter test test/features/local_asr/data/hybrid_inference_coordinator_test.dart test/features/recording/presentation/recording_controller_test.dart test/features/recording/presentation/recording_panel_test.dart`

Expected: all local/cloud/fallback and gesture tests pass.

### Task 6: Add Engine-Aware UI And End-to-End Verification

**Files:**
- Modify: `lib/features/recording/presentation/screens/recording_screen.dart`
- Modify: `lib/features/profile/presentation/screens/profile_screen.dart`
- Test: `test/features/recording/presentation/recording_screen_test.dart`
- Test: `test/features/profile/presentation/screens/profile_screen_test.dart`

- [ ] **Step 1: Write failing widget tests for readiness labels and download controls**

Verify `Cloud siap`, `Model diunduh · 42%`, `Menyiapkan model lokal`, `Lokal siap`, `Beralih ke cloud`, and `Offline · model belum tersedia`. Verify profile exposes storage size, version, download/retry, and remove actions.

- [ ] **Step 2: Implement compact recording status and profile model management**

Keep model download details outside the hold control. The recording badge reports the active engine; profile owns explicit download, retry, and removal commands.

- [ ] **Step 3: Run widget tests and full Flutter suite**

Run: `rtk flutter test`

Expected: all Flutter tests pass.

- [ ] **Step 4: Build and install the Android debug APK**

Run: `rtk proxy /opt/flutter/bin/flutter build apk --debug`

Run: `rtk proxy adb install -r build/app/outputs/flutter-apk/app-debug.apk`

Expected: build and installation succeed on the target Android device.

- [ ] **Step 5: Run device benchmark and parity checklist**

Measure cold model load, warm attempt start, real-time factor, peak memory, final phoneme output, local-to-cloud fallback, interrupted/resumed download, retry preservation, and ayat navigation. Accept local-primary rollout only when predictions match the Python INT8 model on the same WAV fixtures and warm attempt start remains below 500 ms.

- [ ] **Step 6: Run final static and backend compatibility checks**

Run: `rtk flutter analyze`

Run: `rtk pytest api/tests tests/test_repeat_aware_retry.py`

Expected: analyzer and all selected backend tests pass.
