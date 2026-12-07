import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

class _FakeRunner implements ProcessRunner {
  _FakeRunner(this.responses);

  final Map<String, CommandResult> responses;

  @override
  Future<CommandResult> run(String executable, List<String> arguments) async {
    final result = responses[executable];
    if (result == null) {
      throw ProcessException(executable, arguments, 'not found');
    }
    return result;
  }

  @override
  Future<ProcessHandle> start(String executable, List<String> arguments) {
    throw UnimplementedError();
  }
}

void main() {
  group('SettingsStore', () {
    test('retorna default quando arquivo nao existe e persiste alteracoes', () async {
      final tempDir = Directory.systemTemp.createTempSync('droidshot_cfg_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final store = SettingsStore(
        file: File(p.join(tempDir.path, 'settings.json')),
      );

      expect(await store.load(), equals(const AppSettings()));

      const updated = AppSettings(
        outputDir: 'D:/Prints',
        adbPath: 'C:/adb.exe',
        scrcpyPath: 'C:/scrcpy.exe',
        defaultPresetName: 'Qualidade',
      );
      await store.save(updated);

      expect(await store.load(), equals(updated));
    });
  });

  group('CaptureFiles history', () {
    test('lista PNGs ordenados do mais novo para o mais antigo e remove arquivo', () async {
      final tempDir = Directory.systemTemp.createTempSync('droidshot_hist_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      const files = CaptureFiles();
      const device = Device(
        serial: 'emulator-5554',
        state: DeviceState.ready,
        model: 'Pixel 8',
      );
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);

      final older = await files.saveScreenshot(
        directory: tempDir,
        device: device,
        pngBytes: pngBytes,
        timestamp: DateTime(2026, 12, 7, 10, 0, 0),
      );
      final newer = await files.saveScreenshot(
        directory: tempDir,
        device: device,
        pngBytes: pngBytes,
        timestamp: DateTime(2026, 12, 7, 10, 5, 0),
      );
      await older.setLastModified(DateTime(2026, 12, 7, 10, 0, 0));
      await newer.setLastModified(DateTime(2026, 12, 7, 10, 5, 0));
      await File(p.join(tempDir.path, 'ignore.txt')).writeAsString('nope');

      final listed = await files.listCaptures(directory: tempDir);
      expect(listed.length, 2);
      expect(listed.first.path, newer.path);
      expect(listed.last.path, older.path);

      await files.deleteCapture(newer.path);
      final afterDelete = await files.listCaptures(directory: tempDir);
      expect(afterDelete.length, 1);
      expect(afterDelete.first.path, older.path);
    });
  });

  group('ToolChecker', () {
    test('retorna primeira linha quando disponivel e erro quando ausente', () async {
      final checker = ToolChecker(
        runner: _FakeRunner({
          'adb': CommandResult(
            exitCode: 0,
            stdoutBytes: Uint8List.fromList(
              utf8.encode('Android Debug Bridge version 1.0.41\nVersion 35.0.0\n'),
            ),
            stderr: '',
          ),
        }),
      );

      final adbStatus = await checker.checkAdb('adb');
      expect(adbStatus.available, isTrue);
      expect(adbStatus.summary, 'Versão 1.0.41');

      final scrcpyStatus = await checker.checkScrcpy('scrcpy');
      expect(scrcpyStatus.available, isFalse);
      expect(scrcpyStatus.summary, 'Não encontrado (scrcpy)');
    });
  });
}
