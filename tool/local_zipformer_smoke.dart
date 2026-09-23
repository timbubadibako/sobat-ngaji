import 'dart:io';
import 'dart:typed_data';

import 'package:sobat_ngaji/features/local_asr/data/zipformer_local_service.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 3) {
    stderr.writeln('Usage: dart run tool/local_zipformer_smoke.dart MODEL TOKENS WAV');
    exitCode = 64;
    return;
  }
  final wav = await File(arguments[2]).readAsBytes();
  if (wav.length < 44 || String.fromCharCodes(wav.take(4)) != 'RIFF') {
    throw const FormatException('Smoke input harus berupa WAV PCM16.');
  }
  final service = ZipformerLocalService();
  try {
    await service.load(
      modelPath: arguments[0],
      tokensPath: arguments[1],
      nativeLibraryPath: Platform.environment['SHERPA_LIB_DIR'],
    );
    await service.startAttempt();
    const chunkBytes = 3200;
    for (var offset = 44; offset < wav.length; offset += chunkBytes) {
      final end = (offset + chunkBytes).clamp(0, wav.length);
      await service.acceptPcm16(Uint8List.sublistView(wav, offset, end));
    }
    stdout.writeln(await service.finishAttempt());
  } finally {
    await service.dispose();
  }
}
