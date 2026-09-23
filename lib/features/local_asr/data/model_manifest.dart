class ModelArtifact {
  const ModelArtifact({
    required this.fileName,
    required this.url,
    required this.byteSize,
    required this.sha256,
  });

  factory ModelArtifact.fromJson(Map<String, dynamic> json) => ModelArtifact(
    fileName: json['fileName'] as String,
    url: json['url'] as String,
    byteSize: json['byteSize'] as int,
    sha256: json['sha256'] as String,
  );

  final String fileName;
  final String url;
  final int byteSize;
  final String sha256;
}

class LocalModelManifest {
  const LocalModelManifest({
    required this.modelId,
    required this.version,
    required this.minimumRuntimeVersion,
    required this.sampleRate,
    required this.featureDim,
    required this.decodingMethod,
    required this.model,
    required this.tokens,
    required this.phonemeMap,
  });

  factory LocalModelManifest.fromJson(Map<String, dynamic> json) {
    final runtime = json['minimumRuntimeVersion'] as int;
    if (runtime > supportedRuntimeVersion) {
      throw const FormatException('Model membutuhkan runtime aplikasi yang lebih baru.');
    }
    return LocalModelManifest(
      modelId: json['modelId'] as String,
      version: json['version'] as String,
      minimumRuntimeVersion: runtime,
      sampleRate: json['sampleRate'] as int,
      featureDim: json['featureDim'] as int,
      decodingMethod: json['decodingMethod'] as String,
      model: ModelArtifact.fromJson(json['model'] as Map<String, dynamic>),
      tokens: ModelArtifact.fromJson(json['tokens'] as Map<String, dynamic>),
      phonemeMap: ModelArtifact.fromJson(
        json['phonemeMap'] as Map<String, dynamic>,
      ),
    );
  }

  static const supportedRuntimeVersion = 1;

  final String modelId;
  final String version;
  final int minimumRuntimeVersion;
  final int sampleRate;
  final int featureDim;
  final String decodingMethod;
  final ModelArtifact model;
  final ModelArtifact tokens;
  final ModelArtifact phonemeMap;
}
