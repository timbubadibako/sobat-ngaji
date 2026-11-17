import 'dart:typed_data';

import 'zipformer_native_io.dart'
    if (dart.library.js_interop) 'zipformer_native_web.dart';

class ZipformerConfig {
  const ZipformerConfig({
    required this.modelPath,
    required this.tokensPath,
    this.sampleRate = 16000,
    this.featureDim = 80,
    this.numThreads = 2,
    this.provider = 'cpu',
    this.decodingMethod = 'greedy_search',
    this.nativeLibraryPath,
  });

  final String modelPath;
  final String tokensPath;
  final int sampleRate;
  final int featureDim;
  final int numThreads;
  final String provider;
  final String decodingMethod;
  final String? nativeLibraryPath;
}

abstract interface class ZipformerNative {
  Future<void> load(ZipformerConfig config);
  Future<void> createStream();
  Future<String> acceptSamples(Float32List samples, int sampleRate);
  Future<String> finishStream();
  Future<void> freeStream();
  Future<void> dispose();
}

class ZipformerLocalService {
  ZipformerLocalService({ZipformerNative? native})
    : _native = native ?? createZipformerNative();

  static const sampleRate = 16000;

  final ZipformerNative _native;
  bool _loaded = false;
  bool _attemptActive = false;

  bool get isLoaded => _loaded;
  bool get isAttemptActive => _attemptActive;

  Future<void> load({
    required String modelPath,
    required String tokensPath,
    int sampleRate = 16000,
    int featureDim = 80,
    int numThreads = 2,
    String provider = 'cpu',
    String decodingMethod = 'greedy_search',
    String? nativeLibraryPath,
  }) async {
    await _native.load(
      ZipformerConfig(
        modelPath: modelPath,
        tokensPath: tokensPath,
        sampleRate: sampleRate,
        featureDim: featureDim,
        numThreads: numThreads,
        provider: provider,
        decodingMethod: decodingMethod,
        nativeLibraryPath: nativeLibraryPath,
      ),
    );
    _loaded = true;
  }

  Future<void> startAttempt() async {
    if (!_loaded) return;
    if (_attemptActive) {
      await cancelAttempt();
    }
    await _native.createStream();
    _attemptActive = true;
  }

  Future<void> beginAttempt() => startAttempt();

  Future<String> acceptPcm16(Uint8List chunk) async {
    if (!_loaded || !_attemptActive) return '';
    final floatList = Float32List(chunk.length ~/ 2);
    final byteData = ByteData.sublistView(chunk);
    for (var i = 0; i < floatList.length; i++) {
      floatList[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return _native.acceptSamples(floatList, sampleRate);
  }

  Future<String> pushPcmChunk(Float32List samples) async {
    if (!_loaded) throw StateError('Zipformer belum dimuat.');
    if (!_attemptActive) throw StateError('Sesi evaluasi belum dimulai.');
    return _native.acceptSamples(samples, sampleRate);
  }

  Future<String> finishAttempt() async {
    if (!_loaded || !_attemptActive) return '';
    try {
      return await _native.finishStream();
    } finally {
      _attemptActive = false;
      await _native.freeStream();
    }
  }

  Future<void> cancelAttempt() async {
    if (!_attemptActive) return;
    try {
      await _native.freeStream();
    } finally {
      _attemptActive = false;
    }
  }

  Future<void> dispose() async {
    _attemptActive = false;
    _loaded = false;
    await _native.dispose();
  }
}