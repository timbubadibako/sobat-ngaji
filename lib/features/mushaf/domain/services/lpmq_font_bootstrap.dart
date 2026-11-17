import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Bootstraps the official Kemenag LPMQ Isep Misbah TTF font into Flutter's FontLoader
/// so it works immediately even during active Hot Reload sessions without full rebuild.
class LpmqFontBootstrap {
  static bool _isLoaded = false;
  static bool _isLoading = false;

  static const List<String> _fontUrls = [
    'https://raw.githubusercontent.com/muktyas/quranmuks-kemenag/main/LPMQ%20IsepMisbah.ttf',
    'https://cdn.jsdelivr.net/gh/muktyas/quranmuks-kemenag@main/LPMQ%20IsepMisbah.ttf',
  ];

  static bool get isLoaded => _isLoaded;

  static Future<bool> ensureLoaded() async {
    if (_isLoaded) return true;
    if (_isLoading) {
      while (_isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return _isLoaded;
    }

    _isLoading = true;
    try {
      Uint8List? fontBytes;

      // 1. Try loading from bundled asset
      try {
        final byteData = await rootBundle.load('assets/fonts/LPMQ_IsepMisbah.ttf');
        fontBytes = byteData.buffer.asUint8List();
      } catch (_) {
        // Not in asset bundle yet (e.g. dev server running without full rebuild)
      }

      // 2. If asset bundle failed, load from local disk cache or download once
      if (fontBytes == null) {
        final docDir = await getApplicationDocumentsDirectory();
        final file = File('${docDir.path}/LPMQ_IsepMisbah.ttf');
        if (await file.exists() && (await file.length()) > 50000) {
          fontBytes = await file.readAsBytes();
        } else {
          final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 15)));
          for (final url in _fontUrls) {
            try {
              final response = await dio.get<List<int>>(
                url,
                options: Options(responseType: ResponseType.bytes),
              );
              if (response.data != null && response.data!.isNotEmpty) {
                fontBytes = Uint8List.fromList(response.data!);
                await file.writeAsBytes(fontBytes, flush: true);
                break;
              }
            } catch (err) {
              debugPrint('[LpmqFontBootstrap] Failed to download from $url: $err');
            }
          }
        }
      }

      if (fontBytes != null) {
        // Register to both 'LPMQ' and 'LPMQIsepMisbah'
        for (final family in ['LPMQ', 'LPMQIsepMisbah']) {
          final loader = FontLoader(family);
          loader.addFont(Future.value(ByteData.view(fontBytes.buffer)));
          await loader.load();
        }
        _isLoaded = true;
      }
    } catch (e) {
      debugPrint('[LpmqFontBootstrap] Failed to bootstrap LPMQ font: $e');
    } finally {
      _isLoading = false;
    }

    return _isLoaded;
  }
}
