import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/reference_audio_service.dart';

class ReferenceAudioState {
  const ReferenceAudioState({this.isPlaying = false, this.activeUrl});

  final bool isPlaying;
  final String? activeUrl;
}

class ReferenceAudioController extends AsyncNotifier<ReferenceAudioState> {
  @override
  Future<ReferenceAudioState> build() async => const ReferenceAudioState();

  Future<void> toggle(String audioUrl) async {
    final previous = state.valueOrNull ?? const ReferenceAudioState();
    state = AsyncLoading<ReferenceAudioState>().copyWithPrevious(state);
    state = await AsyncValue.guard(() async {
      final playing = await ref
          .read(referenceAudioServiceProvider)
          .toggle(audioUrl);
      return ReferenceAudioState(
        isPlaying: playing,
        activeUrl: playing ? audioUrl : previous.activeUrl,
      );
    });
  }

  Future<void> stop() async {
    await ref.read(referenceAudioServiceProvider).stop();
    state = const AsyncData(ReferenceAudioState());
  }
}

final referenceAudioControllerProvider =
    AsyncNotifierProvider<ReferenceAudioController, ReferenceAudioState>(
      ReferenceAudioController.new,
    );
