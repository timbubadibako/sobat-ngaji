import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sobat_ngaji/app/app.dart';
import 'package:sobat_ngaji/app/router.dart';
import 'package:sobat_ngaji/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:sobat_ngaji/features/auth/domain/entities/auth_session.dart';
import 'package:sobat_ngaji/features/auth/domain/entities/auth_tokens.dart';
import 'package:sobat_ngaji/features/auth/domain/entities/auth_user.dart';
import 'package:sobat_ngaji/features/auth/domain/repositories/auth_repository.dart';
import 'package:sobat_ngaji/features/evaluation/data/services/evaluation_service.dart';
import 'package:sobat_ngaji/features/home/data/datasources/home_remote_data_source.dart';
import 'package:sobat_ngaji/features/home/data/repositories/home_repository_impl.dart';
import 'package:sobat_ngaji/features/insight/data/repositories/insight_repository_impl.dart';
import 'package:sobat_ngaji/features/practice/data/datasources/practice_local_data_source.dart';
import 'package:sobat_ngaji/features/practice/data/repositories/practice_repository_impl.dart';
import 'package:sobat_ngaji/features/practice/data/services/reference_audio_service.dart';
import 'package:sobat_ngaji/features/recording/data/repositories/recording_repository_impl.dart';
import 'package:sobat_ngaji/features/recording/domain/entities/recording_state.dart';
import 'package:sobat_ngaji/features/recording/domain/repositories/recording_repository.dart';
import 'package:sobat_ngaji/features/recording/presentation/controllers/recording_controller.dart';

void main() {
  testWidgets('unauthenticated app opens Login after splash', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepository(authenticated: false),
          ),
          homeRemoteDataSourceProvider.overrideWithValue(
            const MockHomeRemoteDataSource(),
          ),
          practiceLocalDataSourceProvider.overrideWithValue(
            const MockPracticeLocalDataSource(),
          ),
        ],
        child: const SobatNgajiApp(),
      ),
    );

    await tester.pump();
    expect(find.byKey(const ValueKey('spectrum-wave')), findsOneWidget);
    expect(find.text('Sobat Ngaji'), findsOneWidget);

    await _pumpUntilFound(tester, find.text('Masuk ke Sobat Ngaji'));
    expect(find.text('Masuk ke Sobat Ngaji'), findsOneWidget);
    expect(find.text('CONTINUE LEARNING'), findsNothing);
  });

  testWidgets('authenticated app flow completes practice evaluation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          homeRemoteDataSourceProvider.overrideWithValue(
            const MockHomeRemoteDataSource(),
          ),
          practiceLocalDataSourceProvider.overrideWithValue(
            const MockPracticeLocalDataSource(),
          ),
          recordingRepositoryProvider.overrideWithValue(
            _FakeRecordingRepository(),
          ),
          referenceAudioServiceProvider.overrideWithValue(
            MockReferenceAudioService(),
          ),
          evaluationServiceProvider.overrideWithValue(
            const MockEvaluationService(),
          ),
          insightRepositoryProvider.overrideWithValue(
            const InsightRepositoryImpl(),
          ),
        ],
        child: const SobatNgajiApp(),
      ),
    );

    await _pumpUntilFound(tester, find.text('CONTINUE LEARNING'));
    if (find.text('CONTINUE LEARNING').evaluate().isEmpty) {
      final texts = tester.widgetList<Text>(find.byType(Text)).map((text) {
        return text.data ?? text.textSpan?.toPlainText() ?? '';
      }).toList();
      fail('Home did not render. Visible texts: $texts');
    }
    expect(find.text('CONTINUE LEARNING'), findsOneWidget);

    await tester.tap(find.byTooltip('Practice'));
    await _pumpUntilFound(tester, find.text('Frasa kurasi'));
    expect(find.text('Frasa kurasi'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).last, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ad-Dhuha').first);
    await _pumpUntilFound(tester, find.text('Dengar referensi'));
    expect(find.text('Dengar referensi'), findsOneWidget);
    expect(find.text('وَالضُّحَىٰ'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SobatNgajiApp)),
    );
    expect(
      container.read(recordingControllerProvider).practiceId,
      'ad_dhuha_1',
    );

    await tester.drag(find.byType(Scrollable).last, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut ke rekaman'));
    await _pumpUntilFound(tester, find.text('Recording'));
    expect(find.text('Recording'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).last, const Offset(0, -220));
    await tester.pumpAndSettle();
    final recorder = container.read(recordingControllerProvider.notifier);
    unawaited(recorder.start('ad_dhuha_1'));
    await _pumpUntilFound(
      tester,
      find.text('Merekam. Jaga tempo tetap stabil.'),
    );
    await tester.pump(const Duration(milliseconds: 1100));
    await recorder.stop();
    await _pumpUntilFound(tester, find.text('Evaluation Card'));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('recording-main-action')),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const ValueKey('recording-main-action')), findsOneWidget);
    expect(find.text('Kecocokan'), findsOneWidget);
    expect(find.text('Riwayat percobaan'), findsOneWidget);
    expect(find.text('Lihat evaluasi awal'), findsNothing);

    await tester.tap(find.byTooltip('Insight'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      container.read(goRouterProvider).routeInformationProvider.value.uri.path,
      '/insight',
    );
    expect(find.text('Tunggu sampai pemrosesan bacaan selesai.'), findsNothing);
  });

  testWidgets('top-level tabs can switch with horizontal swipe', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          homeRemoteDataSourceProvider.overrideWithValue(
            const MockHomeRemoteDataSource(),
          ),
          practiceLocalDataSourceProvider.overrideWithValue(
            const MockPracticeLocalDataSource(),
          ),
        ],
        child: const SobatNgajiApp(),
      ),
    );

    await _pumpUntilFound(tester, find.text('CONTINUE LEARNING'));

    await tester.drag(find.byType(SobatNgajiApp), const Offset(-280, 0));
    await _pumpUntilFound(tester, find.text('Baca per halaman standar.'));
    expect(find.text('Baca per halaman standar.'), findsOneWidget);

    await tester.drag(find.byType(SobatNgajiApp), const Offset(-280, 0));
    await _pumpUntilFound(tester, find.text('Frasa kurasi'));
    expect(find.text('Frasa kurasi'), findsOneWidget);

    await tester.drag(find.byType(SobatNgajiApp), const Offset(280, 0));
    await _pumpUntilFound(tester, find.text('Baca per halaman standar.'));
    expect(find.text('Baca per halaman standar.'), findsOneWidget);
  });
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  final visibleTexts = tester.widgetList<Text>(find.byType(Text)).map((text) {
    return text.data ?? text.textSpan?.toPlainText() ?? '';
  }).toList();
  fail('Finder timed out: $finder. Visible texts: $visibleTexts');
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.authenticated = true});

  final bool authenticated;
  final AuthSession _session = const AuthSession(
    user: AuthUser(id: 'user_1', name: 'Alya', email: 'alya@sobat.ngaji'),
    tokens: AuthTokens(accessToken: 'access', refreshToken: 'refresh'),
  );

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession?> restoreSession() async =>
      authenticated ? _session : null;

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    return _session;
  }

  @override
  Future<AuthSession> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    return _session;
  }
}

class _FakeRecordingRepository implements RecordingRepository {
  final StreamController<RecordingEvent> _events = StreamController.broadcast();

  @override
  Future<void> cancelRecorder() async {}

  @override
  Future<void> cancelStreaming(String sessionId) async {}

  @override
  Future<RecordingSession> createSession(String practiceId) async {
    return RecordingSession(
      id: 'session_1',
      practiceId: practiceId,
      realtimeUrl: 'ws://test/session_1',
      realtimeToken: '',
    );
  }

  @override
  Future<void> notifyRecordingStopped(String sessionId) async {}

  @override
  Future<void> finishStreaming(String sessionId) async {
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 10), () {
        _events.add(
          RecordingEvent(
            name: 'evaluation.completed',
            description: 'Evaluation completed',
            receivedAt: DateTime.now(),
            resultId: 'result_1',
          ),
        );
      }),
    );
  }

  @override
  Future<bool> openPermissionSettings() async => true;

  @override
  Future<double> readAmplitude() async => 0.6;

  @override
  Future<bool> requestMicrophonePermission() async => true;

  @override
  Future<String?> sendAudioChunk(
    String sessionId,
    int sequence,
    Uint8List chunk,
  ) async => null;

  @override
  Future<Stream<Uint8List>> startRecorder(String sessionId) async =>
      const Stream.empty();

  @override
  Future<RecordingEngine> startStreaming(String sessionId) async =>
      RecordingEngine.cloud;

  @override
  Future<String> stopRecorder(String sessionId) async => '/tmp/test.m4a';

  @override
  Future<String> submitRecording({
    required String sessionId,
    required String filePath,
    required int durationMs,
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(1);
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 10), () {
        _events.add(
          RecordingEvent(
            name: 'evaluation.completed',
            description: 'Evaluation completed',
            receivedAt: DateTime.now(),
            resultId: 'result_1',
          ),
        );
      }),
    );
    return 'result_1';
  }

  @override
  Stream<RecordingEvent> watchSession(RecordingSession session) {
    scheduleMicrotask(() {
      _events.add(
        RecordingEvent(
          name: 'session.ready',
          description: 'Ready',
          receivedAt: DateTime.now(),
          readiness: RecordingReadiness.ready,
        ),
      );
    });
    return _events.stream;
  }
}
