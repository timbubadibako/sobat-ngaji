import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/core/network/api_client.dart';
import 'package:sobat_ngaji/core/storage/secure_storage_service.dart';

void main() {
  test('non-auth 401 never leaks credential error into feature UI', () {
    final request = RequestOptions(path: '/practice-sessions');
    final failure = mapDioFailure(
      DioException(
        requestOptions: request,
        response: Response<Map<String, dynamic>>(
          requestOptions: request,
          statusCode: 401,
          data: const {
            'error': {
              'code': 'invalid_credentials',
              'message': 'Kata sandi salah.',
            },
          },
        ),
      ),
      fallbackCode: 'session_create_failed',
      fallbackMessage: 'Sesi latihan belum berhasil dibuat.',
    );

    expect(failure.code, 'auth_token_expired');
    expect(failure.message, 'Sesi berakhir. Silakan masuk kembali.');
    expect(failure.message, isNot(contains('sandi')));
  });

  test('login 401 keeps credential-specific guidance', () {
    final request = RequestOptions(path: '/auth/login');
    final failure = mapDioFailure(
      DioException(
        requestOptions: request,
        response: Response<void>(requestOptions: request, statusCode: 401),
      ),
      fallbackCode: 'auth_request_failed',
      fallbackMessage: 'Autentikasi belum berhasil.',
    );

    expect(failure.code, 'auth_invalid_credentials');
    expect(failure.message, 'Email atau password belum sesuai.');
  });

  test('parallel 401 responses share one refresh and retry', () async {
    final storage = _MemorySecureStorageService();
    await storage.write(
      'auth_session',
      jsonEncode({
        'user': {'id': 'user_1', 'name': 'Alya', 'email': 'a@example.com'},
        'tokens': {
          'accessToken': 'expired_access',
          'refreshToken': 'valid_refresh',
        },
      }),
    );
    final adapter = _RefreshAdapter();
    final client = createApiClient(
      storage,
      baseUrl: 'http://localhost/v1',
      adapter: adapter,
    );

    final responses = await Future.wait([
      client.get<Map<String, dynamic>>('/home'),
      client.get<Map<String, dynamic>>('/practice-items'),
      client.get<Map<String, dynamic>>('/profile'),
    ]);

    expect(responses.map((response) => response.statusCode), everyElement(200));
    expect(adapter.refreshCalls, 1);
    expect(adapter.successfulProtectedCalls, 3);
    final persisted = jsonDecode(
      (await storage.read('auth_session'))!,
    ) as Map<String, dynamic>;
    final tokens = persisted['tokens'] as Map<String, dynamic>;
    expect(tokens['accessToken'], 'fresh_access');
    expect(tokens['refreshToken'], 'rotated_refresh');
  });
}

class _RefreshAdapter implements HttpClientAdapter {
  int refreshCalls = 0;
  int successfulProtectedCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/auth/refresh')) {
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return ResponseBody.fromString(
        jsonEncode({
          'accessToken': 'fresh_access',
          'refreshToken': 'rotated_refresh',
          'expiresIn': 3600,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    if (options.headers['Authorization'] == 'Bearer fresh_access') {
      successfulProtectedCalls++;
      return ResponseBody.fromString(
        jsonEncode({'ok': true}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    return ResponseBody.fromString(
      jsonEncode({
        'error': {'code': 'auth_token_expired'},
      }),
      401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _MemorySecureStorageService extends SecureStorageService {
  _MemorySecureStorageService() : super(const FlutterSecureStorage());

  final Map<String, String> _values = {};

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
