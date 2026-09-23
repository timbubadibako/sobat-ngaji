import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/bundled_model_installer.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_model_store.dart';
import 'package:sobat_ngaji/features/local_asr/data/model_download_service.dart';
import 'package:sobat_ngaji/features/local_asr/data/model_manifest.dart';

void main() {
  late Directory root;

  setUp(() async => root = await Directory.systemTemp.createTemp('local-model-test'));
  tearDown(() async => root.delete(recursive: true));

  test('resumes partial artifact and activates only after checksum passes', () async {
    final modelBytes = [1, 2, 3, 4];
    final tokenBytes = [5, 6];
    final manifest = _manifest(modelBytes, tokenBytes);
    final store = LocalModelStore(root);
    final partial = store.partialFile(manifest.version, manifest.model);
    await partial.parent.create(recursive: true);
    await partial.writeAsBytes(modelBytes.take(2).toList());
    final transport = _FakeTransport({
      manifest.model.url: modelBytes,
      manifest.tokens.url: tokenBytes,
      manifest.phonemeMap.url: tokenBytes,
    });

    final installed = await ModelDownloadService(
      store: store,
      transport: transport,
    ).install(manifest);

    expect(transport.starts[manifest.model.url], 2);
    expect(installed.modelPath, endsWith('model.onnx'));
    expect(await store.installed(manifest), isNotNull);
    expect(await partial.exists(), isFalse);
  });

  test('rejects and removes an artifact with invalid checksum', () async {
    final manifest = _manifest([1, 2, 3], [4]);
    final store = LocalModelStore(root);
    final transport = _FakeTransport({
      manifest.model.url: [9, 9, 9],
      manifest.tokens.url: [4],
      manifest.phonemeMap.url: [4],
    });

    await expectLater(
      ModelDownloadService(store: store, transport: transport).install(manifest),
      throwsStateError,
    );
    expect(await store.partialFile(manifest.version, manifest.model).exists(), isFalse);
    expect(await store.activeFile(manifest.version, manifest.model).exists(), isFalse);
  });

  test('rejects a manifest requiring a newer runtime', () {
    expect(
      () => LocalModelManifest.fromJson({
        'minimumRuntimeVersion': 2,
      }),
      throwsFormatException,
    );
  });

  test('bundled installer copies and verifies every required artifact', () async {
    final manifest = _manifest([1, 2], [3]);
    final store = LocalModelStore(root);
    final bundle = _MemoryBundle({
      'assets/local_asr/model/model.onnx': [1, 2],
      'assets/local_asr/model/tokens.txt': [3],
      'assets/local_asr/model/map.json': [3],
    });

    final installed = await BundledModelInstaller(
      store: store,
      bundle: bundle,
    ).install(manifest);

    expect(await File(installed.modelPath).readAsBytes(), [1, 2]);
    expect(await File(installed.tokensPath).readAsBytes(), [3]);
    expect(await File(installed.phonemeMapPath).readAsBytes(), [3]);
  });
}

LocalModelManifest _manifest(List<int> model, List<int> tokens) =>
    LocalModelManifest(
      modelId: 'test',
      version: '1',
      minimumRuntimeVersion: 1,
      sampleRate: 16000,
      featureDim: 80,
      decodingMethod: 'greedy_search',
      model: ModelArtifact(
        fileName: 'model.onnx',
        url: 'https://example.test/model',
        byteSize: model.length,
        sha256: sha256.convert(model).toString(),
      ),
      tokens: ModelArtifact(
        fileName: 'tokens.txt',
        url: 'https://example.test/tokens',
        byteSize: tokens.length,
        sha256: sha256.convert(tokens).toString(),
      ),
      phonemeMap: ModelArtifact(
        fileName: 'map.json',
        url: 'https://example.test/map',
        byteSize: tokens.length,
        sha256: sha256.convert(tokens).toString(),
      ),
    );

class _FakeTransport implements ModelDownloadTransport {
  _FakeTransport(this.files);

  final Map<String, List<int>> files;
  final Map<String, int> starts = {};

  @override
  Future<Stream<List<int>>> open(Uri uri, {required int startAt}) async {
    starts[uri.toString()] = startAt;
    return Stream.value(files[uri.toString()]!.skip(startAt).toList());
  }
}

class _MemoryBundle extends CachingAssetBundle {
  _MemoryBundle(this.assets);

  final Map<String, List<int>> assets;

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(assets[key]!);
    return ByteData.sublistView(bytes);
  }
}
