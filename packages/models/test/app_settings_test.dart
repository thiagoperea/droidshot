import 'package:droidshot_models/droidshot_models.dart';
import 'package:test/test.dart';

void main() {
  group('AppSettings', () {
    test('serializa e desserializa JSON preservando valores', () {
      const settings = AppSettings(
        outputDir: 'D:/Capturas',
        adbPath: 'C:/platform-tools/adb.exe',
        scrcpyPath: 'C:/scrcpy/scrcpy.exe',
        defaultPresetName: 'Demo',
      );

      final restored = AppSettings.fromJson(settings.toJson());
      expect(restored, equals(settings));
    });

    test('normaliza caminhos vazios para defaults', () {
      const settings = AppSettings(
        outputDir: '   ',
        adbPath: '',
        scrcpyPath: '  ',
      );

      expect(settings.effectiveOutputDir, isNull);
      expect(settings.effectiveAdbPath, 'adb');
      expect(settings.effectiveScrcpyPath, 'scrcpy');
    });
  });

  group('CaptureEntry', () {
    test('extrai deviceLabel do nome padronizado e formata tamanho', () {
      final entry = CaptureEntry(
        path: '/tmp/2026-12-07_14-30-00_pixel-8.png',
        fileName: '2026-12-07_14-30-00_pixel-8.png',
        modifiedAt: DateTime(2026, 12, 7, 14, 30),
        sizeBytes: 2048,
      );

      expect(entry.deviceLabel, 'pixel-8');
      expect(entry.formattedSize, '2.0 KB');
    });
  });
}
