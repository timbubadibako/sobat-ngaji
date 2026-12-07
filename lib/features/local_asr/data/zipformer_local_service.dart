import 'dart:typed_data';

import 'zipformer_native_io.dart'
    if (dart.library.js_interop) 'zipformer_native_web.dart';

/// ============================================================================
/// [SUP BAB III - Subbab 3.4.1] Peran Zipformer CTC sebagai Speech Tokenizer
/// Hasil dekode on-device Sherpa-ONNX beserta token diskrit (`tokens.txt`),
/// timestamp emisi (untuk normalisasi tempo d1), dan latensi inferensi riil.
/// ============================================================================
class ZipformerDecodeResult {
  const ZipformerDecodeResult({
    required this.text,
    this.tokens = const [],
    this.timestamps = const [],
    this.latencyMs = 0,
  });

  /// String gabungan deret fonem hipotesis siswa H.
  final String text;

  /// [Sherpa-ONNX Feature #1] Deret token diskrit sesuai `tokens.txt`
  /// (termasuk token multi-karakter mad `اا`..`اااااا` dan ghunnah `ممم`, `ننن`).
  final List<String> tokens;

  /// [Sherpa-ONNX Feature #2] Timestamp (detik) emisi tiap token dari lapisan CTC,
  /// digunakan untuk menghitung durasi rata-rata 1 harakat pembaca (d1) dan ambang T_mad/T_ghunnah.
  final List<double> timestamps;

  /// [SUP Subbab 3.6.3] Waktu inferensi akustik riil (ms) di dalam Isolate Sherpa-ONNX.
  final int latencyMs;

  static const empty = ZipformerDecodeResult(text: '');
}

class ZipformerConfig {
  const ZipformerConfig({
    required this.modelPath,
    required this.tokensPath,
    this.sampleRate = 16000,
    this.featureDim = 80,
    this.numThreads = 0, // 0 = auto-detect optimal (2..4) per device CPU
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

/// Extended native contract exposing `tokens`, `timestamps`, and exact decode `latencyMs`.
abstract interface class ZipformerMetaNative implements ZipformerNative {
  Future<ZipformerDecodeResult> acceptSamplesWithMeta(
    Float32List samples,
    int sampleRate,
  );
  Future<ZipformerDecodeResult> finishStreamWithMeta();
}

class ZipformerLocalService {
  ZipformerLocalService({ZipformerNative? native})
    : _native = native ?? createZipformerNative();

  static const sampleRate = 16000;

  final ZipformerNative _native;
  bool _loaded = false;
  bool _attemptActive = false;

  /// Reusable conversion buffer to reduce GC churn during 16 kHz PCM streaming.
  Float32List? _pcmFloatScratch;

  bool get isLoaded => _loaded;
  bool get isAttemptActive => _attemptActive;

  Future<void> load({
    required String modelPath,
    required String tokensPath,
    int sampleRate = 16000,
    int featureDim = 80,
    int numThreads = 0,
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

  Float32List _pcm16ToFloat32(Uint8List chunk) {
    final sampleCount = chunk.length ~/ 2;
    var buffer = _pcmFloatScratch;
    if (buffer == null || buffer.length != sampleCount) {
      buffer = Float32List(sampleCount);
      _pcmFloatScratch = buffer;
    }
    final byteData = ByteData.sublistView(chunk);
    for (var i = 0; i < sampleCount; i++) {
      buffer[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return buffer;
  }

  Future<String> acceptPcm16(Uint8List chunk) async {
    if (!_loaded || !_attemptActive) return '';
    return _native.acceptSamples(_pcm16ToFloat32(chunk), sampleRate);
  }

  /// Menerima PCM 16-bit mono 16 kHz dan mengembalikan teks, `tokens`, `timestamps`, serta `latencyMs` riil.
  Future<ZipformerDecodeResult> acceptPcm16WithMeta(Uint8List chunk) async {
    if (!_loaded || !_attemptActive) return ZipformerDecodeResult.empty;
    final samples = _pcm16ToFloat32(chunk);
    final native = _native;
    if (native is ZipformerMetaNative) {
      return native.acceptSamplesWithMeta(samples, sampleRate);
    }
    final sw = Stopwatch()..start();
    final text = await native.acceptSamples(samples, sampleRate);
    sw.stop();
    return ZipformerDecodeResult(text: text, latencyMs: sw.elapsedMilliseconds);
  }

  Future<String> pushPcmChunk(Float32List samples) async {
    if (!_loaded) throw StateError('Zipformer belum dimuat.');
    if (!_attemptActive) throw StateError('Sesi evaluasi belum dimulai.');
    return _native.acceptSamples(samples, sampleRate);
  }

  Future<String> finishAttempt() async {
    final res = await finishAttemptWithMeta();
    return res.text;
  }

  /// Mengakhiri stream CTC dan mengembalikan hasil akhir beserta `tokens`, `timestamps`, dan `latencyMs` riil.
  Future<ZipformerDecodeResult> finishAttemptWithMeta() async {
    if (!_loaded || !_attemptActive) return ZipformerDecodeResult.empty;
    try {
      final native = _native;
      if (native is ZipformerMetaNative) {
        return await native.finishStreamWithMeta();
      }
      final sw = Stopwatch()..start();
      final text = await native.finishStream();
      sw.stop();
      return ZipformerDecodeResult(text: text, latencyMs: sw.elapsedMilliseconds);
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
    _pcmFloatScratch = null;
    await _native.dispose();
  }
}
