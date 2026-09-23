import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/local_model_state.dart';
import 'model_manifest.dart';

class LocalModelStore {
  LocalModelStore(this.root);

  final Directory root;

  Directory versionDirectory(String version) => Directory('${root.path}/$version');
  File partialFile(String version, ModelArtifact artifact) =>
      File('${root.path}/$version/${artifact.fileName}.part');
  File activeFile(String version, ModelArtifact artifact) =>
      File('${root.path}/$version/${artifact.fileName}');

  Future<bool> verify(File file, ModelArtifact artifact) async {
    if (!await file.exists() || await file.length() != artifact.byteSize) return false;
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString() == artifact.sha256;
  }

  Future<void> activate(String version, ModelArtifact artifact) async {
    final partial = partialFile(version, artifact);
    final active = activeFile(version, artifact);
    if (await active.exists()) await active.delete();
    await partial.rename(active.path);
  }

  Future<InstalledLocalModel?> installed(LocalModelManifest manifest) async {
    final model = activeFile(manifest.version, manifest.model);
    final tokens = activeFile(manifest.version, manifest.tokens);
    final phonemeMap = activeFile(manifest.version, manifest.phonemeMap);
    if (!await verify(model, manifest.model) || !await verify(tokens, manifest.tokens)) {
      return null;
    }
    if (!await verify(phonemeMap, manifest.phonemeMap)) return null;
    return InstalledLocalModel(
      version: manifest.version,
      modelPath: model.path,
      tokensPath: tokens.path,
      phonemeMapPath: phonemeMap.path,
    );
  }
}
