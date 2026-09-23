import 'package:flutter/services.dart';

import '../domain/local_model_state.dart';
import 'local_model_store.dart';
import 'model_download_service.dart';
import 'model_manifest.dart';

class BundledModelInstaller implements LocalModelInstaller {
  BundledModelInstaller({
    required this.store,
    AssetBundle? bundle,
  }) : bundle = bundle ?? rootBundle;

  final LocalModelStore store;
  final AssetBundle bundle;

  @override
  Future<InstalledLocalModel> install(
    LocalModelManifest manifest, {
    void Function(double progress)? onProgress,
  }) async {
    final artifacts = [manifest.model, manifest.tokens, manifest.phonemeMap];
    final total = artifacts.fold<int>(0, (sum, item) => sum + item.byteSize);
    var completed = 0;
    await store.versionDirectory(manifest.version).create(recursive: true);

    for (final artifact in artifacts) {
      final active = store.activeFile(manifest.version, artifact);
      if (await store.verify(active, artifact)) {
        completed += artifact.byteSize;
        onProgress?.call(completed / total);
        continue;
      }
      final data = await bundle.load(
        'assets/local_asr/model/${artifact.fileName}',
      );
      final partial = store.partialFile(manifest.version, artifact);
      await partial.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      if (!await store.verify(partial, artifact)) {
        if (await partial.exists()) await partial.delete();
        throw StateError('Checksum asset ${artifact.fileName} tidak valid.');
      }
      await store.activate(manifest.version, artifact);
      completed += artifact.byteSize;
      onProgress?.call(completed / total);
    }

    final installed = await store.installed(manifest);
    if (installed == null) throw StateError('Aktivasi model bundled gagal.');
    return installed;
  }
}
