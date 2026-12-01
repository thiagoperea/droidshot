import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:droidshot/main.dart';
import 'package:droidshot/src/capture_controller.dart';
import 'package:droidshot_core/droidshot_core.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRunner implements ProcessRunner {
  _FakeRunner(this.pngBytes);

  final Uint8List pngBytes;

  @override
  Future<CommandResult> run(String executable, List<String> arguments) async {
    if (arguments.contains('devices')) {
      return CommandResult(
        exitCode: 0,
        stdoutBytes: Uint8List.fromList(
          utf8.encode(
            'List of devices attached\n'
            'emulator-5554 device model:Pixel_8 transport_id:1\n',
          ),
        ),
        stderr: '',
      );
    }
    return CommandResult(exitCode: 0, stdoutBytes: pngBytes, stderr: '');
  }
}

// 1x1 transparent PNG
final _valid1x1Png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

void main() {
  testWidgets('lists ready device and captures screenshot', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('droidshot_test_');
    addTearDown(() => tempDir.deleteSync(recursive: true));

    final controller = CaptureController(
      adb: AdbClient(runner: _FakeRunner(_valid1x1Png)),
      capturesDirectory: tempDir,
    );

    await tester.pumpWidget(DroidshotApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Pixel 8 (emulator-5554)'), findsOneWidget);

    await tester.runAsync(() => controller.takeScreenshot());
    await tester.pump();

    expect(controller.lastScreenshot, isNotNull);
    expect(controller.lastScreenshot!.existsSync(), isTrue);
  });
}
