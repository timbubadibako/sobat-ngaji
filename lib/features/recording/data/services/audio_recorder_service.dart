import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// Audio recorder abstraction for microphone permission and lifecycle.
abstract interface class AudioRecorderService {
  Future<bool> requestPermission();

  Future<bool> openSettings();

  Future<Stream<Uint8List>> start(String sessionId);

  Future<void> cancel();

  Future<double> amplitude();

  Future<String> stop(String sessionId);
}

class NativeAudioRecorderService implements AudioRecorderService {
  NativeAudioRecorderService() : _recorder = AudioRecorder();

  final AudioRecorder _recorder;
  RandomAccessFile? _fallbackFile;
  String? _fallbackPath;
  int _pcmBytes = 0;

  @override
  Future<bool> requestPermission() => _recorder.hasPermission();

  @override
  Future<bool> openSettings() => openAppSettings();

  @override
  Future<Stream<Uint8List>> start(String sessionId) async {
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/sobat_ngaji_$sessionId.wav';
    final file = await File(path).open(mode: FileMode.write);
    await file.writeFrom(List<int>.filled(44, 0));
    _fallbackFile = file;
    _fallbackPath = path;
    _pcmBytes = 0;
    final source = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
    return source.asyncMap((chunk) async {
      final target = _fallbackFile;
      if (target != null) {
        await target.writeFrom(chunk);
        _pcmBytes += chunk.length;
      }
      return chunk;
    });
  }

  @override
  Future<void> cancel() async {
    await _recorder.cancel();
    await _fallbackFile?.close();
    _fallbackFile = null;
    final path = _fallbackPath;
    _fallbackPath = null;
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  @override
  Future<double> amplitude() async {
    final value = await _recorder.getAmplitude();
    return ((value.current + 60) / 60).clamp(0, 1);
  }

  @override
  Future<String> stop(String sessionId) async {
    await _recorder.stop();
    final file = _fallbackFile;
    final path = _fallbackPath;
    if (file == null || path == null || path.isEmpty) {
      throw StateError('Recorder tidak menghasilkan file audio.');
    }
    await file.setPosition(0);
    await file.writeFrom(_wavHeader(_pcmBytes));
    await file.close();
    _fallbackFile = null;
    _fallbackPath = null;
    final output = File(path);
    if (!await output.exists() || await output.length() <= 44) {
      throw StateError('File rekaman kosong.');
    }
    return path;
  }

  Uint8List _wavHeader(int dataLength) {
    final bytes = ByteData(44);
    void text(int offset, String value) {
      for (var index = 0; index < value.length; index++) {
        bytes.setUint8(offset + index, value.codeUnitAt(index));
      }
    }

    text(0, 'RIFF');
    bytes.setUint32(4, 36 + dataLength, Endian.little);
    text(8, 'WAVE');
    text(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, 16000, Endian.little);
    bytes.setUint32(28, 32000, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    text(36, 'data');
    bytes.setUint32(40, dataLength, Endian.little);
    return bytes.buffer.asUint8List();
  }

  Future<void> dispose() => _recorder.dispose();
}

/// Mock recorder used until native recording integration lands.
class MockAudioRecorderService implements AudioRecorderService {
  const MockAudioRecorderService();

  @override
  Future<bool> requestPermission() async {
    // TODO(jrilym): Replace with platform microphone permission package.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return true;
  }

  @override
  Future<bool> openSettings() async => true;

  @override
  Future<Stream<Uint8List>> start(String sessionId) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return const Stream.empty();
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<double> amplitude() async => 0.55;

  @override
  Future<String> stop(String sessionId) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return 'mock://$sessionId.m4a';
  }
}

final audioRecorderServiceProvider = Provider<AudioRecorderService>((ref) {
  final service = NativeAudioRecorderService();
  ref.onDispose(service.dispose);
  return service;
});
