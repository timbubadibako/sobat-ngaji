import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';

const _authSessionKey = 'auth_session';

abstract interface class ReferenceAudioService {
  Future<bool> toggle(String audioUrl);

  Future<void> stop();
}

class NativeReferenceAudioService implements ReferenceAudioService {
  NativeReferenceAudioService(this._storage) : _player = AudioPlayer();

  final SecureStorageService _storage;
  final AudioPlayer _player;
  String? _currentUrl;

  @override
  Future<bool> toggle(String audioUrl) async {
    final resolvedUrl = _resolveUrl(audioUrl);
    if (_currentUrl == resolvedUrl && _player.playing) {
      await _player.pause();
      return false;
    }

    if (_currentUrl != resolvedUrl) {
      final token = await _accessToken();
      await _player.setUrl(
        resolvedUrl,
        headers: token == null ? null : {'Authorization': 'Bearer $token'},
      );
      _currentUrl = resolvedUrl;
    }
    unawaited(_player.play());
    return true;
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    _currentUrl = null;
  }

  String _resolveUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) return value;
    return Uri.parse(apiBaseUrl).resolve(value).toString();
  }

  Future<String?> _accessToken() async {
    final raw = await _storage.read(_authSessionKey);
    if (raw == null) return null;
    try {
      final session = jsonDecode(raw) as Map<String, dynamic>;
      final tokens = session['tokens'] as Map<String, dynamic>?;
      return tokens?['accessToken'] as String?;
    } on Object {
      return null;
    }
  }

  Future<void> dispose() => _player.dispose();
}

class MockReferenceAudioService implements ReferenceAudioService {
  bool _playing = false;

  @override
  Future<bool> toggle(String audioUrl) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _playing = !_playing;
    return _playing;
  }

  @override
  Future<void> stop() async {
    _playing = false;
  }
}

final referenceAudioServiceProvider = Provider<ReferenceAudioService>((ref) {
  final service = NativeReferenceAudioService(
    ref.watch(secureStorageServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});
