import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../errors/app_failure.dart';
import '../storage/secure_storage_service.dart';

const _authSessionKey = 'auth_session';

/// Local backend base URL while production deployment is pending.
final apiBaseUrl = _resolveApiBaseUrl();

String _resolveApiBaseUrl() {
  const override = String.fromEnvironment('API_BASE_URL');
  if (override.isNotEmpty) return override;
  return switch (AppConfig.environment) {
    'production' => 'https://api.sobat-ngaji.app/v1',
    'staging' => 'https://staging-api.sobat-ngaji.app/v1',
    // Dev tunnel fallback: https://xvcs1ml0-8000.asse.devtunnels.ms/v1
    _ => 'http://127.0.0.1:8000/v1',
  };
}

/// Shared Dio client for HTTP data sources.
final apiClientProvider = Provider<Dio>((ref) {
  return createApiClient(ref.watch(secureStorageServiceProvider));
});

Dio createApiClient(
  SecureStorageService secureStorage, {
  String? baseUrl,
  HttpClientAdapter? adapter,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: const {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    _AuthHeaderInterceptor(dio, secureStorage),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;

  return dio;
}

class _AuthHeaderInterceptor extends Interceptor {
  _AuthHeaderInterceptor(this._dio, this._secureStorage);

  final Dio _dio;
  final SecureStorageService _secureStorage;
  Future<String?>? _refreshingAccessToken;
  static const _retriedKey = 'auth_refresh_retried';

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_isPublicPath(options.path)) {
      handler.next(options);
      return;
    }

    final rawSession = await _secureStorage.read(_authSessionKey);
    final accessToken = _readAccessToken(rawSession);
    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    handler.next(options);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final options = error.requestOptions;
    final canRefresh = error.response?.statusCode == 401 &&
        !_isPublicPath(options.path) &&
        options.extra[_retriedKey] != true;
    if (!canRefresh) {
      handler.next(error);
      return;
    }

    final accessToken = await _refreshAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      handler.next(error);
      return;
    }

    try {
      options.extra[_retriedKey] = true;
      options.headers['Authorization'] = 'Bearer $accessToken';
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<String?> _refreshAccessToken() async {
    final activeRefresh = _refreshingAccessToken;
    if (activeRefresh != null) return activeRefresh;

    final refresh = _performRefresh();
    _refreshingAccessToken = refresh;
    try {
      return await refresh;
    } finally {
      if (identical(_refreshingAccessToken, refresh)) {
        _refreshingAccessToken = null;
      }
    }
  }

  Future<String?> _performRefresh() async {
    final rawSession = await _secureStorage.read(_authSessionKey);
    if (rawSession == null) return null;

    try {
      final session = jsonDecode(rawSession) as Map<String, dynamic>;
      final tokens = Map<String, dynamic>.from(
        session['tokens'] as Map<String, dynamic>? ?? const {},
      );
      final refreshToken = tokens['refreshToken'] as String?;
      if (refreshToken == null || refreshToken.isEmpty) return null;

      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data ?? const <String, dynamic>{};
      final accessToken =
          data['accessToken'] as String? ?? data['access_token'] as String?;
      final rotatedRefreshToken =
          data['refreshToken'] as String? ?? data['refresh_token'] as String?;
      if (accessToken == null ||
          accessToken.isEmpty ||
          rotatedRefreshToken == null ||
          rotatedRefreshToken.isEmpty) {
        return null;
      }

      tokens['accessToken'] = accessToken;
      tokens['refreshToken'] = rotatedRefreshToken;
      session['tokens'] = tokens;
      await _secureStorage.write(_authSessionKey, jsonEncode(session));
      return accessToken;
    } on Object {
      return null;
    }
  }

  bool _isPublicPath(String path) {
    return path.contains('/auth/login') ||
        path.contains('/auth/signup') ||
        path.contains('/auth/refresh') ||
        path.contains('/health');
  }

  String? _readAccessToken(String? rawSession) {
    if (rawSession == null) return null;

    try {
      final session = jsonDecode(rawSession) as Map<String, dynamic>;
      final tokens = session['tokens'] as Map<String, dynamic>?;
      return tokens?['accessToken'] as String?;
    } on Object {
      return null;
    }
  }
}

AppFailure mapDioFailure(
  Object error, {
  required String fallbackCode,
  required String fallbackMessage,
}) {
  if (error is! DioException) {
    return AppFailure(code: fallbackCode, message: fallbackMessage);
  }

  if (error.response?.statusCode == 401) {
    final isAuthRequest =
        error.requestOptions.path.contains('/auth/login') ||
        error.requestOptions.path.contains('/auth/signup');
    return AppFailure(
      code: isAuthRequest ? 'auth_invalid_credentials' : 'auth_token_expired',
      message: isAuthRequest
          ? 'Email atau password belum sesuai.'
          : 'Sesi berakhir. Silakan masuk kembali.',
    );
  }

  final data = error.response?.data;
  if (data is Map<String, dynamic>) {
    final errorBody = data['error'];
    if (errorBody is Map<String, dynamic>) {
      return AppFailure(
        code: errorBody['code'] as String? ?? fallbackCode,
        message: errorBody['message'] as String? ?? fallbackMessage,
      );
    }
  }

  return AppFailure(code: fallbackCode, message: fallbackMessage);
}
