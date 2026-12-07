/// Representa um arquivo de screenshot salvo no histórico.
class CaptureEntry {
  const CaptureEntry({
    required this.path,
    required this.fileName,
    required this.modifiedAt,
    required this.sizeBytes,
  });

  final String path;
  final String fileName;
  final DateTime modifiedAt;
  final int sizeBytes;

  /// Extrai o rótulo do aparelho a partir do padrão `YYYY-MM-DD_HH-mm-ss_<label>.png`.
  String get deviceLabel {
    final match = RegExp(
      r'^\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}_(.+)\.png$',
      caseSensitive: false,
    ).firstMatch(fileName);
    if (match != null) {
      return match.group(1)!;
    }
    return fileName;
  }

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CaptureEntry &&
        other.path == path &&
        other.fileName == fileName &&
        other.modifiedAt == modifiedAt &&
        other.sizeBytes == sizeBytes;
  }

  @override
  int get hashCode => Object.hash(path, fileName, modifiedAt, sizeBytes);
}
