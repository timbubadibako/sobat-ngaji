import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/zipformer_local_service.dart';

void main() {
  test('reuses recognizer and creates one stream per attempt', () async {
    final native = _FakeZipformerNative();
    final service = ZipformerLocalService(native: native);
    await service.load(modelPath: 'model.onnx', tokensPath: 'tokens.txt');

    await service.startAttempt();
    await service.acceptPcm16(Uint8List.fromList([0, 0, 255, 127]));
    await service.finishAttempt();
    await service.startAttempt();

    expect(native.recognizerLoads, 1);
    expect(native.streamCreates, 2);
    expect(native.receivedSamples.single[0], 0);
    expect(native.receivedSamples.single[1], closeTo(32767 / 32768, 1e-6));
  });

  test('finishing frees only the attempt stream', () async {
    final native = _FakeZipformerNative();
    final service = ZipformerLocalService(native: native);
    await service.load(modelPath: 'model.onnx', tokensPath: 'tokens.txt');
    await service.startAttempt();

    final result = await service.finishAttempt();

    expect(result, 'final');
    expect(native.streamFrees, 1);
    expect(native.recognizerFrees, 0);
    await service.dispose();
    expect(native.recognizerFrees, 1);
  });
}

class _FakeZipformerNative implements ZipformerNative {
  int recognizerLoads = 0;
  int recognizerFrees = 0;
  int streamCreates = 0;
  int streamFrees = 0;
  final List<List<double>> receivedSamples = [];

  @override
  Future<void> load(ZipformerConfig config) async => recognizerLoads++;

  @override
  Future<void> createStream() async => streamCreates++;

  @override
  Future<String> acceptSamples(Float32List samples, int sampleRate) async {
    receivedSamples.add(samples.toList());
    return 'partial';
  }

  @override
  Future<String> finishStream() async => 'final';

  @override
  Future<void> freeStream() async => streamFrees++;

  @override
  Future<void> dispose() async => recognizerFrees++;
}
