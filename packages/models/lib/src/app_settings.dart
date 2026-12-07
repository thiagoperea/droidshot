/// Configurações persistidas do aplicativo.
class AppSettings {
  const AppSettings({
    this.outputDir,
    this.adbPath = 'adb',
    this.scrcpyPath = 'scrcpy',
    this.defaultPresetName = 'Padrão',
  });

  final String? outputDir;
  final String adbPath;
  final String scrcpyPath;
  final String defaultPresetName;

  String get effectiveAdbPath =>
      adbPath.trim().isEmpty ? 'adb' : adbPath.trim();

  String get effectiveScrcpyPath =>
      scrcpyPath.trim().isEmpty ? 'scrcpy' : scrcpyPath.trim();

  String? get effectiveOutputDir {
    final trimmed = outputDir?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  AppSettings copyWith({
    String? outputDir,
    bool clearOutputDir = false,
    String? adbPath,
    String? scrcpyPath,
    String? defaultPresetName,
  }) {
    return AppSettings(
      outputDir: clearOutputDir ? null : (outputDir ?? this.outputDir),
      adbPath: adbPath ?? this.adbPath,
      scrcpyPath: scrcpyPath ?? this.scrcpyPath,
      defaultPresetName: defaultPresetName ?? this.defaultPresetName,
    );
  }

  Map<String, Object?> toJson() => {
    'outputDir': effectiveOutputDir,
    'adbPath': effectiveAdbPath,
    'scrcpyPath': effectiveScrcpyPath,
    'defaultPresetName': defaultPresetName,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    return AppSettings(
      outputDir: json['outputDir'] as String?,
      adbPath: (json['adbPath'] as String?) ?? 'adb',
      scrcpyPath: (json['scrcpyPath'] as String?) ?? 'scrcpy',
      defaultPresetName: (json['defaultPresetName'] as String?) ?? 'Padrão',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.effectiveOutputDir == effectiveOutputDir &&
        other.effectiveAdbPath == effectiveAdbPath &&
        other.effectiveScrcpyPath == effectiveScrcpyPath &&
        other.defaultPresetName == defaultPresetName;
  }

  @override
  int get hashCode => Object.hash(
    effectiveOutputDir,
    effectiveAdbPath,
    effectiveScrcpyPath,
    defaultPresetName,
  );
}
