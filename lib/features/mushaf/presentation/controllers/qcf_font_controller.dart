import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/services/qcf_font_service.dart';

/// Singleton service provider for QCF fonts.
final qcfFontServiceProvider = Provider<QcfFontService>((ref) {
  final service = QcfFontService();
  ref.onDispose(service.dispose);
  return service;
});

/// Async notifier that loads the font for [pageNumber] and kicks off
/// the background spreading preload (radius ±5 pages).
final qcfPageFontProvider =
    FutureProvider.family<bool, int>((ref, pageNumber) async {
  final service = ref.watch(qcfFontServiceProvider);

  // 1. Ensure current page is ready
  final loaded = await service.ensureFontLoaded(pageNumber);

  // 2. Spread cache preload to surrounding pages (page - 5 .. page + 5)
  service.preloadSurrounding(pageNumber, radius: 5);

  return loaded;
});
