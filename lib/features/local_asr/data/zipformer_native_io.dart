import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'zipformer_local_service.dart';

ZipformerNative createZipformerNative() => SherpaZipformerNative();

class SherpaZipformerNative implements ZipformerNative {
  SendPort? _commands;
  Isolate? _isolate;
  ReceivePort? _exitPort;
  ReceivePort? _errorPort;

  @override
  Future<void> load(ZipformerConfig config) async {
    final ready = ReceivePort();
    _exitPort = ReceivePort();
    _errorPort = ReceivePort();

    final isolate = await Isolate.spawn(
      _isolateEntry,
      [
        ready.sendPort,
        config.modelPath,
        config.tokensPath,
        config.sampleRate,
        config.featureDim,
        config.numThreads,
        config.provider,
        config.decodingMethod,
        config.nativeLibraryPath,
      ],
      onExit: _exitPort!.sendPort,
      onError: _errorPort!.sendPort,
    );
    _isolate = isolate;

    final response = await ready.first;
    if (response is Map && response['error'] != null) {
      throw StateError(response['error'] as String);
    }
    _commands = response as SendPort;
  }

  @override
  Future<void> createStream() async {
    await _send('create');
  }

  @override
  Future<String> acceptSamples(Float32List samples, int sampleRate) async {
    final text = await _send('accept', [samples, sampleRate]);
    return text as String;
  }

  @override
  Future<String> finishStream() async {
    final text = await _send('finish');
    return text as String;
  }

  @override
  Future<void> freeStream() async {
    await _send('free');
  }

  @override
  Future<void> dispose() async {
    try {
      if (_commands != null) {
        await _send('dispose');
      }
    } catch (_) {}
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _commands = null;
    _exitPort?.close();
    _errorPort?.close();
  }

  Future<Object?> _send(String command, [Object? data]) async {
    final commands = _commands;
    if (commands == null) throw StateError('Zipformer isolate belum diinisialisasi.');
    final reply = ReceivePort();
    commands.send([command, data, reply.sendPort]);
    final response = await reply.first;
    reply.close();
    if (response is Map && response['error'] != null) {
      throw StateError(response['error'] as String);
    }
    return response;
  }
}

Future<void> _isolateEntry(List<Object?> arguments) async {
  final ready = arguments[0] as SendPort;
  try {
    var nativePath = arguments[8] as String?;
    if (Platform.isWindows) {
      if (nativePath == null) {
        try {
          final uri = await Isolate.resolvePackageUri(
            Uri.parse('package:sherpa_onnx_windows/'),
          );
          if (uri != null) {
            final arch =
                Platform.version.toLowerCase().contains('arm64') ? 'arm64' : 'x64';
            final candidate = File(
              '${uri.toFilePath()}..\\windows\\$arch\\onnxruntime.dll',
            );
            if (candidate.existsSync()) {
              nativePath = candidate.parent.path;
            }
          }
        } catch (_) {}
      }
      if (nativePath != null) {
        final ortPath = '$nativePath\\onnxruntime.dll';
        if (File(ortPath).existsSync()) {
          DynamicLibrary.open(ortPath);
        }
      }
    }
    sherpa.initBindings(nativePath);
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