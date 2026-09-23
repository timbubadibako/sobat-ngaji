import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_model_store.dart';
import 'package:sobat_ngaji/features/local_asr/data/local_phoneme_map.dart';
import 'package:sobat_ngaji/features/local_asr/data/model_download_service.dart';
import 'package:sobat_ngaji/features/local_asr/data/model_manifest.dart';
import 'package:sobat_ngaji/features/local_asr/data/zipformer_local_service.dart';
import 'package:sobat_ngaji/features/local_asr/domain/local_model_state.dart';
import 'package:sobat_ngaji/features/local_asr/presentation/local_model_controller.dart';

void main() {
  test('concurrent preparation installs and loads the model once', () async {
    final root = await Directory.systemTemp.createTemp('model-controller');
    addTearDown(() => root.delete(recursive: true));
    final manifest = _manifest();
    final installer = _FakeInstaller(root.path);
    final native = _FakeNative();
    final service = ZipformerLocalService(native: native);
    final container = ProviderContainer(
      overrides: [
        localModelManifestProvider.overrideWith((ref) async => manifest),
        localModelStoreProvider.overrideWith(
          (ref) async => LocalModelStore(root),
        ),
        localModelInstallerProvider.overrideWith((ref) async => installer),
        zipformerLocalServiceProvider.overrideWithValue(service),
        localPhonemeMapProvider.overrideWith(
          (ref) async => LocalPhonemeMap(const {'ا': 'ا'}),
        ),
      ],
    );
    addTearDown(container.dispose);

    await Future.wait([
      container.read(localModelControllerProvider.notifier).prepare(),
      container.read(localModelControllerProvider.notifier).prepare(),
    ]);

    expect(installer.calls, 1);
    expect(native.loads, 1);
    expect(container.read(localModelControllerProvider).phase, LocalModelPhase.ready);
  });
}

LocalModelManifest _manifest() {
  const bytes = [1];
  final artifact = ModelArtifact(
    fileName: 'artifact',
    url: '/artifact',
    byteSize: 1,
    sha256: sha256.convert(bytes).toString(),
  );
  return LocalModelManifest(
    modelId: 'test',
    version: '1',
    minimumRuntimeVersion: 1,
    sampleRate: 16000,
    featureDim: 80,
    decodingMethod: 'greedy_search',
    model: artifact,
    tokens: artifact,
    phonemeMap: artifact,
  );
}

class _FakeInstaller implements LocalModelInstaller {
  _FakeInstaller(this.root);

  final String root;
  int calls = 0;

  @override
  Future<InstalledLocalModel> install(
    LocalModelManifest manifest, {
    void Function(double progress)? onProgress,
  }) async {
    calls++;
    onProgress?.call(1);
    return InstalledLocalModel(
      version: manifest.version,
      modelPath: '$root/model.onnx',
      tokensPath: '$root/tokens.txt',
      phonemeMapPath: '$root/map.json',
    );
  }
}

class _FakeNative implements ZipformerNative {
  int loads = 0;

  @override
  Future<void> load(ZipformerConfig config) async => loads++;
  @override
  Future<String> acceptSamples(Float32List samples, int sampleRate) async => '';
  @override
  Future<void> createStream() async {}
  @override
  Future<void> dispose() async {}
  @override
  Future<void> freeStream() async {}
  @override
  Future<String> finishStream() async => '';
}
