import 'dart:async';
import 'package:flutter/foundation.dart';

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/entities/auth_user.dart';
import 'auth_remote_data_source.dart';

/// Production-ready Supabase Auth Data Source.
/// Connects directly to Supabase Auth (`auth.users`) & auto-creates profile in `profiles`.
class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  SupabaseAuthRemoteDataSource([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final session = res.session;
      final user = res.user;

      if (user == null || session == null) {
        throw const AppFailure(
          code: 'auth_invalid_credentials',
          message: 'Email atau kata sandi tidak cocok.',
        );
      }

      return AuthSession(
        user: AuthUser(
          id: user.id,
          name: (user.userMetadata?['name'] as String?) ??
              user.email?.split('@').first ??
              'Santri',
          email: user.email ?? '',
        ),
        tokens: AuthTokens(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken ?? '',
        ),
      );
    } on AuthException catch (e) {
      debugPrint('[SupabaseAuth] AuthException: ${e.message} (code: ${e.statusCode})');
      throw AppFailure(
        code: 'auth_failed',
        message: _mapAuthError(e.message),
      );
    } on AppFailure {
      rethrow;
    } catch (e, stack) {
      debugPrint('[SupabaseAuth] Unexpected error: $e\n$stack');
      throw AppFailure(
        code: 'auth_error',
        message: 'Koneksi gagal: $e',
      );
    }
  }

  @override
  Future<AuthSession> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'name': name.trim(),
          'avatar_seed': 'Rayyan',
        },
      );

      final session = res.session;
      final user = res.user;

      if (user == null) {
        throw const AppFailure(
          code: 'auth_signup_failed',
          message: 'Gagal membuat akun. Silakan coba lagi.',
        );
      }

      // Auto login if session is empty (e.g. autoconfirm without immediate session)
      String accessToken = session?.accessToken ?? '';
      String refreshToken = session?.refreshToken ?? '';

      if (accessToken.isEmpty) {
        try {
          final loginRes = await _client.auth.signInWithPassword(
            email: email.trim(),
            password: password,
          );
          accessToken = loginRes.session?.accessToken ?? '';
          refreshToken = loginRes.session?.refreshToken ?? '';
        } catch (_) {}
      }

      return AuthSession(
        user: AuthUser(
          id: user.id,
          name: name.trim(),
          email: user.email ?? '',
        ),
        tokens: AuthTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
        ),
      );
    } on AuthException catch (e) {
      throw AppFailure(
        code: 'auth_signup_failed',
        message: _mapAuthError(e.message),
      );
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw AppFailure(
        code: 'auth_error',
        message: 'Koneksi gagal: $e',
      );
    }
  }

  static String _mapAuthError(String msg) {
    final lower = msg.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (lower.contains('user already registered')) {
      return 'Email sudah terdaftar. Silakan login.';
    }
    if (lower.contains('password')) {
      return 'Kata sandi minimal 6 karakter.';
    }
    return msg;
  }
}
