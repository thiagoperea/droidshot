import 'dart:io';
import 'dart:typed_data';

import 'package:droidshot_models/droidshot_models.dart';
import 'package:path/path.dart' as p;

class CaptureFiles {
  const CaptureFiles();

  static Directory defaultDirectory() {
    final home =
        Platform.environment['USERPROFILE'] ??
        Platform.environment['HOME'] ??
        Directory.current.path;
    return Directory(p.join(home, 'Pictures', 'Droidshot'));
  }

  static Directory resolveDirectory(String? customPath) {
    final trimmed = customPath?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return defaultDirectory();
    }
    return Directory(trimmed);
  }

  static String _buildCaptureName(
    Device device,
    DateTime timestamp,
    String extension,
  ) {
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${timestamp.year}-${two(timestamp.month)}-${two(timestamp.day)}_'
        '${two(timestamp.hour)}-${two(timestamp.minute)}-${two(timestamp.second)}';
    final rawLabel = (device.model ?? device.serial).toLowerCase();
    final safeLabel = rawLabel
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final suffix = safeLabel.isEmpty ? 'android' : safeLabel;
    return '${stamp}_$suffix.$extension';
  }

  static String buildScreenshotName(Device device, DateTime timestamp) =>
      _buildCaptureName(device, timestamp, 'png');

  static String buildRecordingName(Device device, DateTime timestamp) =>
      _buildCaptureName(device, timestamp, 'mkv');

  Future<File> prepareRecordingFile({
    required Directory directory,
    required Device device,
    DateTime? timestamp,
  }) async {
    await directory.create(recursive: true);
    final fileName = buildRecordingName(device, timestamp ?? DateTime.now());
    return File(p.join(directory.path, fileName));
  }

  Future<File> saveScreenshot({
    required Directory directory,
    required Device device,
    required Uint8List pngBytes,
    DateTime? timestamp,
  }) async {
    await directory.create(recursive: true);
    final fileName = buildScreenshotName(device, timestamp ?? DateTime.now());
    final file = File(p.join(directory.path, fileName));
    return file.writeAsBytes(pngBytes, flush: true);
  }

  Future<List<CaptureEntry>> listCaptures({
    required Directory directory,
  }) async {
    if (!await directory.exists()) return const [];

    final entries = <CaptureEntry>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final lower = entity.path.toLowerCase();
      if (!lower.endsWith('.png') &&
          !lower.endsWith('.mkv') &&
          !lower.endsWith('.mp4')) {
        continue;
      }
      final stat = await entity.stat();
      entries.add(
        CaptureEntry(
          path: entity.path,
          fileName: p.basename(entity.path),
          modifiedAt: stat.modified,
          sizeBytes: stat.size,
        ),
      );
    }

    entries.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return entries;
  }

  Future<void> deleteCapture(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
