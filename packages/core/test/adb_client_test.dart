import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:test/test.dart';

class _FakeRunner implements ProcessRunner {
  _FakeRunner(this.handler);

  final Future<CommandResult> Function(String exe, List<String> args) handler;

  @override
  Future<CommandResult> run(String executable, List<String> arguments) =>
      handler(executable, arguments);

  @override
  Future<ProcessHandle> start(String executable, List<String> arguments) =>
      throw UnimplementedError();
}

void main() {
  group('parseAdbDevices', () {
    test('parses ready, unauthorized and offline devices', () {
      const sample = '''
* daemon not running; starting now at tcp:5037
* daemon started successfully
List of devices attached
R58M123456A            device product:beyond1 model:SM_G973F device:beyond1 transport_id:1
emulator-5554          unauthorized transport_id:2
192.168.0.10:5555      offline transport_id:3
''';

      final devices = parseAdbDevices(sample);
      expect(devices, hasLength(3));
      expect(devices[0].serial, 'R58M123456A');
      expect(devices[0].state, DeviceState.ready);
      expect(devices[0].model, 'SM_G973F');
      expect(devices[1].state, DeviceState.unauthorized);
      expect(devices[2].state, DeviceState.offline);
    });
  });

  group('AdbClient', () {
    test('returns PNG bytes on valid screencap', () async {
      final png = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00,
      ]);
      final client = AdbClient(
        runner: _FakeRunner((exe, args) async {
          expect(exe, 'adb');
          expect(args, ['-s', 'ABC', 'exec-out', 'screencap', '-p']);
          return CommandResult(exitCode: 0, stdoutBytes: png, stderr: '');
        }),
      );

      final out = await client.screencap('ABC');
      expect(out, equals(png));
    });

    test('throws AdbException when output is not a valid PNG', () async {
      final client = AdbClient(
        runner: _FakeRunner(
          (_, _) async => CommandResult(
            exitCode: 0,
            stdoutBytes: Uint8List.fromList(utf8.encode('error: closed')),
            stderr: '',
          ),
        ),
      );

      expect(() => client.screencap('ABC'), throwsA(isA<AdbException>()));
    });

    test('throws friendly AdbException when executable is missing', () async {
      final client = AdbClient(
        executable: 'adb-missing',
        runner: _FakeRunner((_, _) async {
          throw const ProcessException('adb-missing', []);
        }),
      );

      expect(() => client.listDevices(), throwsA(isA<AdbException>()));
    });
  });

  group('CaptureFiles', () {
    test('builds predictable screenshot filename', () {
      const device = Device(
        serial: 'R58M123',
        state: DeviceState.ready,
        model: 'Pixel_8 Pro',
      );
      final name = CaptureFiles.buildScreenshotName(
        device,
        DateTime(2026, 12, 1, 14, 5, 9),
      );
      expect(name, '2026-12-01_14-05-09_pixel-8-pro.png');
    });
  });
}
