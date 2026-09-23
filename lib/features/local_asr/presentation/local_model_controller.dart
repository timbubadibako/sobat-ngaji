import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/bundled_model_installer.dart';
import '../data/local_model_store.dart';
import '../data/local_phoneme_map.dart';
import '../data/model_download_service.dart';
import '../data/model_manifest.dart';
import '../data/zipformer_local_service.dart';
import '../domain/local_model_state.dart';

final localModelManifestProvider = FutureProvider<LocalModelManifest>((ref) async {
  final raw = await rootBundle.loadString('assets/local_asr/model_manifest.json');
  return LocalModelManifest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});

final localModelStoreProvider = FutureProvider<LocalModelStore>((ref) async {
  final support = await getApplicationSupportDirectory();
  return LocalModelStore(Directory('${support.path}/local_asr'));
});

final localModelInstallerProvider = FutureProvider<LocalModelInstaller>((ref) async {
  final store = await ref.watch(localModelStoreProvider.future);
  return BundledModelInstaller(
    store: store,
  );
});

final zipformerLocalServiceProvider = Provider<ZipformerLocalService>((ref) {
  final service = ZipformerLocalService();
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

class LocalModelController extends Notifier<LocalModelState> {
  Future<void>? _preparing;

  @override
  LocalModelState build() => const LocalModelState.notInstalled();

  Future<void> prepare() {
    final active = _preparing;
    if (active != null) return active;
    final operation = _prepare();
    _preparing = operation;
    return operation.whenComplete(() {
      if (identical(_preparing, operation)) _preparing = null;
    });
  }

  Future<void> _prepare() async {
    if (state.isReady) return;
    try {
      final manifest = await ref.read(localModelManifestProvider.future);
      final store = await ref.read(localModelStoreProvider.future);
      var installed = await store.installed(manifest);
      if (installed == null) {
        state = const LocalModelState(
          phase: LocalModelPhase.downloading,
        );
        final installer = await ref.read(localModelInstallerProvider.future);
        installed = await installer.install(
          manifest,
          onProgress: (progress) {
            state = LocalModelState(
              phase: LocalModelPhase.downloading,
              progress: progress.clamp(0, 1),
            );
          },
        );
      }
      state = const LocalModelState(phase: LocalModelPhase.verifying);
      await ref
          .read(zipformerLocalServiceProvider)
          .load(
            modelPath: installed.modelPath,
            tokensPath: installed.tokensPath,
          );
      await ref.read(localPhonemeMapProvider.future);
      state = LocalModelState(
        phase: LocalModelPhase.ready,
        progress: 1,
        version: installed.version,
      );
    } on Object catch (error) {
      state = LocalModelState(
        phase: LocalModelPhase.failed,
        message: error.toString(),
      );
    }
  }
}

final localModelControllerProvider =
    NotifierProvider<LocalModelController, LocalModelState>(
      LocalModelController.new,
    );
