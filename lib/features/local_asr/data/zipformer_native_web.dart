import 'dart:typed_data';

import 'zipformer_local_service.dart';

ZipformerNative createZipformerNative() => _WebZipformerNative();

class _WebZipformerNative implements ZipformerNative {
  @override
  Future<void> load(ZipformerConfig config) async {}

  @override
  Future<void> createStream() async {}

  @override
  Future<String> acceptSamples(Float32List samples, int sampleRate) async => '';

  @override
  Future<String> finishStream() async => '';

  @override
  Future<void> freeStream() async {}

  @override
  Future<void> dispose() async {}
}