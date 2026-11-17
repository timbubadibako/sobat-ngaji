import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Manages on-demand downloading, local caching, and dynamic FontLoader
/// registration for King Fahd Complex (QCF V2) page fonts (1..604).
///
/// Features:
/// - Priority load for current page.
/// - Background preloader for a surrounding window (e.g. [page - 5 .. page + 5]).
/// - Disk cache persists forever (offline-ready once downloaded).
class QcfFontService extends ChangeNotifier {
  QcfFontService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;
  final Set<int> _loadedPages = {};
  final Set<int> _loadingPages = {};
  Directory? _cacheDir;

  static const String _cdnBaseUrl =
      'https://raw.githubusercontent.com/quran/quran.com-frontend-next/production/public/fonts/quran/hafs/v2/ttf';

  static String fontNameForPage(int pageNumber) => 'QCF_P$pageNumber';

  bool isPageLoaded(int pageNumber) => _loadedPages.contains(pageNumber);

  Future<Directory> _getCacheDirectory() async {
    if (_cacheDir != null) return _cacheDir!;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/qcf_fonts');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  /// Ensure font for [pageNumber] is downloaded, cached, and loaded into Flutter engine.
  Future<bool> ensureFontLoaded(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > 604) return false;
    if (_loadedPages.contains(pageNumber)) return true;
    if (_loadingPages.contains(pageNumber)) {
      // Wait until loading finishes
      var attempts = 0;
      while (_loadingPages.contains(pageNumber) && attempts < 50) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        attempts++;
      }
      return _loadedPages.contains(pageNumber);
    }

    _loadingPages.add(pageNumber);

    try {
      final dir = await _getCacheDirectory();
      final file = File('${dir.path}/p$pageNumber.ttf');

      Uint8List bytes;
      if (await file.exists() && (await file.length()) > 1000) {
        bytes = await file.readAsBytes();
      } else {
        final url = '$_cdnBaseUrl/p$pageNumber.ttf';
        final response = await _dio.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        if (response.data == null || response.data!.isEmpty) {
          _loadingPages.remove(pageNumber);
          return false;
        }
        bytes = Uint8List.fromList(response.data!);
        await file.writeAsBytes(bytes, flush: true);
      }

      final fontName = fontNameForPage(pageNumber);
      final fontLoader = FontLoader(fontName);
      fontLoader.addFont(Future.value(ByteData.view(bytes.buffer)));
      await fontLoader.load();

      _loadedPages.add(pageNumber);
      _loadingPages.remove(pageNumber);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[QcfFontService] Failed loading font for page $pageNumber: $e');
      _loadingPages.remove(pageNumber);
      return false;
    }
  }

  /// Background spreading preloader: downloads and caches fonts for
  /// [currentPage - radius .. currentPage + radius] without blocking UI.
  void preloadSurrounding(int currentPage, {int radius = 5}) {
    final start = (currentPage - radius).clamp(1, 604);
    final end = (currentPage + radius).clamp(1, 604);

    // Queue in background
    Future.microtask(() async {
      for (var page = start; page <= end; page++) {
        if (!_loadedPages.contains(page) && !_loadingPages.contains(page)) {
          await ensureFontLoaded(page);
          // Yield between pages to avoid saturating network
          await Future<void>.delayed(const Duration(milliseconds: 150));
        }
      }
    });
  }
}
