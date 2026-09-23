import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../domain/local_model_state.dart';
import 'local_model_store.dart';
import 'model_manifest.dart';

abstract interface class ModelDownloadTransport {
  Future<Stream<List<int>>> open(Uri uri, {required int startAt});
}

class DioModelDownloadTransport implements ModelDownloadTransport {
  DioModelDownloadTransport(this.dio);

  final Dio dio;

  @override
  Future<Stream<List<int>>> open(Uri uri, {required int startAt}) async {
    final response = await dio.get<ResponseBody>(
      uri.toString(),
      options: Options(
        responseType: ResponseType.stream,
        headers: startAt > 0 ? {'Range': 'bytes=$startAt-'} : null,
      ),
    );
    final body = response.data;
    if (body == null) throw StateError('Server tidak mengirim artefak model.');
    return body.stream;
  }
}

abstract interface class LocalModelInstaller {
  Future<InstalledLocalModel> install(
    LocalModelManifest manifest, {
    void Function(double progress)? onProgress,
  });
}

class ModelDownloadService implements LocalModelInstaller {
  ModelDownloadService({required this.store, required this.transport});

  final LocalModelStore store;
  final ModelDownloadTransport transport;

  @override
  Future<InstalledLocalModel> install(
    LocalModelManifest manifest, {
    void Function(double progress)? onProgress,
  }) async {
    await store.versionDirectory(manifest.version).create(recursive: true);
    final artifacts = [manifest.model, manifest.tokens, manifest.phonemeMap];
    final totalBytes = artifacts.fold<int>(0, (sum, item) => sum + item.byteSize);
    var completedBytes = 0;
    for (final artifact in artifacts) {
      final active = store.activeFile(manifest.version, artifact);
      if (await store.verify(active, artifact)) {
        completedBytes += artifact.byteSize;
        onProgress?.call(completedBytes / totalBytes);
        continue;
      }
      final partial = store.partialFile(manifest.version, artifact);
      var startAt = await partial.exists() ? await partial.length() : 0;
      if (startAt > artifact.byteSize) {
        await partial.delete();
        startAt = 0;
      }
      final sink = partial.openWrite(mode: startAt == 0 ? FileMode.write : FileMode.append);
      try {
        final stream = await transport.open(Uri.parse(artifact.url), startAt: startAt);
        var received = startAt;
        await for (final chunk in stream) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call((completedBytes + received) / totalBytes);
        }
      } finally {
        await sink.close();
      }
      if (!await store.verify(partial, artifact)) {
        if (await partial.exists()) await partial.delete();
        throw StateError('Checksum ${artifact.fileName} tidak valid.');
      }
      await store.activate(manifest.version, artifact);
      completedBytes += artifact.byteSize;
    }
    final installed = await store.installed(manifest);
    if (installed == null) throw StateError('Aktivasi model lokal gagal.');
    return installed;
  }
}
