enum LocalModelPhase { notInstalled, downloading, verifying, ready, failed }

class LocalModelState {
  const LocalModelState({
    required this.phase,
    this.progress = 0,
    this.version,
    this.message,
  });

  const LocalModelState.notInstalled()
    : this(phase: LocalModelPhase.notInstalled);

  final LocalModelPhase phase;
  final double progress;
  final String? version;
  final String? message;

  bool get isReady => phase == LocalModelPhase.ready;
}

class InstalledLocalModel {
  const InstalledLocalModel({
    required this.version,
    required this.modelPath,
    required this.tokensPath,
    required this.phonemeMapPath,
  });

  final String version;
  final String modelPath;
  final String tokensPath;
  final String phonemeMapPath;
}
