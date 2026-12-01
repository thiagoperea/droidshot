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

  static String buildScreenshotName(Device device, DateTime timestamp) {
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${timestamp.year}-${two(timestamp.month)}-${two(timestamp.day)}_'
        '${two(timestamp.hour)}-${two(timestamp.minute)}-${two(timestamp.second)}';
    final rawLabel = (device.model ?? device.serial).toLowerCase();
    final safeLabel = rawLabel
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final suffix = safeLabel.isEmpty ? 'android' : safeLabel;
    return '${stamp}_$suffix.png';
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
}
