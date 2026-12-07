import 'dart:convert';
import 'dart:io';

import 'package:droidshot_models/droidshot_models.dart';
import 'package:path/path.dart' as p;

/// Persiste [AppSettings] em um arquivo JSON local.
class SettingsStore {
  SettingsStore({File? file}) : file = file ?? defaultFile();

  final File file;

  static File defaultFile() {
    if (Platform.isWindows) {
      final appData =
          Platform.environment['APPDATA'] ??
          Platform.environment['USERPROFILE'] ??
          Directory.current.path;
      return File(p.join(appData, 'droidshot', 'settings.json'));
    }

    final xdgConfig = Platform.environment['XDG_CONFIG_HOME'];
    final home = Platform.environment['HOME'] ?? Directory.current.path;
    final baseDir = (xdgConfig != null && xdgConfig.trim().isNotEmpty)
        ? xdgConfig
        : p.join(home, '.config');
    return File(p.join(baseDir, 'droidshot', 'settings.json'));
  }

  Future<AppSettings> load() async {
    if (!await file.exists()) {
      return const AppSettings();
    }

    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        return const AppSettings();
      }
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) async {
    await file.parent.create(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString('${encoder.convert(settings.toJson())}\n');
  }
}
