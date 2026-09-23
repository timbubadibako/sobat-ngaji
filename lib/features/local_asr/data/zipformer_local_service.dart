import 'dart:typed_data';
import 'dart:isolate';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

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
    : _native = native ?? SherpaZipformerNative();

  static const sampleRate = 16000;

  final ZipformerNative _native;
  bool _loaded = false;
  bool _attemptActive = false;

  bool get isLoaded => _loaded;
  bool get isAttemptActive => _attemptActive;

  Future<void> load({
    required String modelPath,
    required String tokensPath,
    String? nativeLibraryPath,
  }) async {
    if (_loaded) return;
    await _native.load(
      ZipformerConfig(
        modelPath: modelPath,
        tokensPath: tokensPath,
        nativeLibraryPath: nativeLibraryPath,
      ),
    );
    _loaded = true;
  }

  Future<void> startAttempt() async {
    if (!_loaded) throw StateError('Model Zipformer belum dimuat.');
    if (_attemptActive) await cancelAttempt();
    await _native.createStream();
    _attemptActive = true;
  }

  Future<String> acceptPcm16(Uint8List bytes) async {
    if (!_attemptActive) throw StateError('Stream rekaman belum dimulai.');
    if (bytes.length.isOdd) throw ArgumentError('PCM16 harus memiliki byte genap.');
    final samples = Float32List(bytes.length ~/ 2);
    final data = ByteData.sublistView(bytes);
    for (var index = 0; index < samples.length; index++) {
      samples[index] = data.getInt16(index * 2, Endian.little) / 32768.0;
    }
    return _native.acceptSamples(samples, sampleRate);
  }

  Future<String> finishAttempt() async {
    if (!_attemptActive) throw StateError('Stream rekaman belum dimulai.');
    try {
      return await _native.finishStream();
    } finally {
      await _native.freeStream();
      _attemptActive = false;
    }
  }

  Future<void> cancelAttempt() async {
    if (!_attemptActive) return;
    await _native.freeStream();
    _attemptActive = false;
  }

  Future<void> dispose() async {
    await cancelAttempt();
    if (_loaded) await _native.dispose();
    _loaded = false;
  }
}

class SherpaZipformerNative implements ZipformerNative {
  Isolate? _isolate;
  SendPort? _commands;

  @override
  Future<void> load(ZipformerConfig config) async {
    final ready = ReceivePort();
    _isolate = await Isolate.spawn(_zipformerWorker, [
      ready.sendPort,
      config.modelPath,
      config.tokensPath,
      config.sampleRate,
      config.featureDim,
      config.numThreads,
      config.provider,
      config.decodingMethod,
      config.nativeLibraryPath,
    ]);
    final response = await ready.first;
    ready.close();
    if (response is! SendPort) {
      _isolate?.kill(priority: Isolate.immediate);
      _isolate = null;
      throw StateError(response.toString());
    }
    _commands = response;
  }

  @override
  Future<void> createStream() async {
    await _request('create');
  }

  @override
  Future<String> acceptSamples(Float32List samples, int sampleRate) async {
    return (await _request('accept', [samples, sampleRate])) as String;
  }

  @override
  Future<String> finishStream() async {
    return (await _request('finish')) as String;
  }

  @override
  Future<void> freeStream() async {
    if (_commands != null) await _request('free');
  }

  @override
  Future<void> dispose() async {
    if (_commands != null) await _request('dispose');
    _commands = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
  }

  Future<Object?> _request(String command, [Object? data]) async {
    final commands = _commands;
    if (commands == null) throw StateError('Recognizer belum dimuat.');
    final reply = ReceivePort();
    commands.send([command, data, reply.sendPort]);
    final response = await reply.first;
    reply.close();
    if (response is Map && response['error'] != null) {
      throw StateError(response['error'].toString());
    }
    return response;
  }
}

void _zipformerWorker(List<Object?> arguments) {
  final ready = arguments[0] as SendPort;
  try {
    sherpa.initBindings(arguments[8] as String?);
    final recognizer = sherpa.OnlineRecognizer(
      sherpa.OnlineRecognizerConfig(
        feat: sherpa.FeatureConfig(
          sampleRate: arguments[3] as int,
          featureDim: arguments[4] as int,
        ),
        model: sherpa.OnlineModelConfig(
          zipformer2Ctc: sherpa.OnlineZipformer2CtcModelConfig(
            model: arguments[1] as String,
          ),
          tokens: arguments[2] as String,
          numThreads: arguments[5] as int,
          provider: arguments[6] as String,
          debug: false,
          modelType: 'zipformer2_ctc',
        ),
        decodingMethod: arguments[7] as String,
        enableEndpoint: false,
      ),
    );
    sherpa.OnlineStream? stream;
    final commands = ReceivePort();
    ready.send(commands.sendPort);
    commands.listen((message) {
      final request = message as List<Object?>;
      final command = request[0] as String;
      final data = request[1];
      final reply = request[2] as SendPort;
      try {
        switch (command) {
          case 'create':
            stream?.free();
            stream = recognizer.createStream();
            reply.send(true);
            return;
          case 'accept':
            final values = data as List<Object?>;
            final active = stream;
            if (active == null) throw StateError('Stream rekaman belum dimulai.');
            active.acceptWaveform(
              samples: values[0] as Float32List,
              sampleRate: values[1] as int,
            );
            while (recognizer.isReady(active)) {
              recognizer.decode(active);
            }
            reply.send(recognizer.getResult(active).text.trim());
            return;
          case 'finish':
            final active = stream;
            if (active == null) throw StateError('Stream rekaman belum dimulai.');
            active.inputFinished();
            while (recognizer.isReady(active)) {
              recognizer.decode(active);
            }
            reply.send(recognizer.getResult(active).text.trim());
            return;
          case 'free':
            stream?.free();
            stream = null;
            reply.send(true);
            return;
          case 'dispose':
            stream?.free();
            recognizer.free();
            reply.send(true);
            commands.close();
            return;
          default:
            throw StateError('Perintah Zipformer tidak dikenal.');
        }
      } on Object catch (error) {
        reply.send({'error': error.toString()});
      }
    });
  } on Object catch (error) {
    ready.send({'error': error.toString()});
  }
}
