import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:droidshot/main.dart';
import 'package:droidshot/src/state/capture_controller.dart';
import 'package:droidshot/src/state/devices_controller.dart';
import 'package:droidshot/src/state/history_controller.dart';
import 'package:droidshot/src/state/mirror_controller.dart';
import 'package:droidshot/src/state/settings_controller.dart';
import 'package:droidshot_core/droidshot_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProcessHandle implements ProcessHandle {
  final stdoutController = StreamController<List<int>>();
  final stderrController = StreamController<List<int>>();
  final exitCompleter = Completer<int>();
  bool killed = false;

  @override
  Stream<List<int>> get stdout => stdoutController.stream;

  @override
  Stream<List<int>> get stderr => stderrController.stream;

  @override
  Future<int> get exitCode => exitCompleter.future;

  @override
  Future<bool> interrupt() async => kill();

  @override
  bool kill() {
    killed = true;
    if (!stdoutController.isClosed) stdoutController.close();
    if (!stderrController.isClosed) stderrController.close();
    if (!exitCompleter.isCompleted) exitCompleter.complete(0);
    return true;
  }
}

class _FakeRunner implements ProcessRunner {
  _FakeRunner(this.pngBytes);

  final Uint8List pngBytes;
  List<String>? lastStartedArgs;
  _FakeProcessHandle? lastHandle;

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

  @override
  Future<ProcessHandle> start(String executable, List<String> arguments) async {
    lastStartedArgs = arguments;
    final handle = _FakeProcessHandle();
    lastHandle = handle;
    return handle;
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

    final runner = _FakeRunner(_valid1x1Png);
    final devices = DevicesController(
      adb: AdbClient(runner: runner),
      watcher: DeviceWatcher(runner: runner),
    );
    final capture = CaptureController(
      devices: devices,
      adb: AdbClient(runner: runner),
      capturesDirectory: tempDir,
    );
    final mirror = MirrorController(
      devices: devices,
      runner: MirrorRunner(runner: runner),
    );
    addTearDown(() {
      mirror.dispose();
      capture.dispose();
      devices.dispose();
    });

    await tester.pumpWidget(
      DroidshotApp(
        devices: devices,
        capture: capture,
        mirror: mirror,
        autoWatch: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pixel 8 (emulator-5554)'), findsOneWidget);

    await tester.runAsync(() => capture.takeScreenshot());
    await tester.pump();

    expect(capture.lastScreenshot, isNotNull);
    expect(capture.lastScreenshot!.existsSync(), isTrue);
  });

  testWidgets('navigates to Espelhar, applies Demo preset and updates command', (
    tester,
  ) async {
    final runner = _FakeRunner(_valid1x1Png);
    final devices = DevicesController(
      adb: AdbClient(runner: runner),
      watcher: DeviceWatcher(runner: runner),
    );
    final capture = CaptureController(
      devices: devices,
      adb: AdbClient(runner: runner),
    );
    final mirror = MirrorController(
      devices: devices,
      runner: MirrorRunner(runner: runner),
    );
    addTearDown(() {
      mirror.dispose();
      capture.dispose();
      devices.dispose();
    });

    await tester.pumpWidget(
      DroidshotApp(
        devices: devices,
        capture: capture,
        mirror: mirror,
        autoWatch: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Espelhar'));
    await tester.pumpAndSettle();

    expect(find.text('scrcpy -s emulator-5554'), findsOneWidget);

    await tester.tap(find.text('Demo'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'scrcpy -s emulator-5554 --max-size=1280 --show-touches --stay-awake',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Espelhar tela (Ctrl+M)'));
    await tester.pump();

    expect(mirror.isRunning, isTrue);
    expect(runner.lastStartedArgs, [
      '-s',
      'emulator-5554',
      '--max-size=1280',
      '--show-touches',
      '--stay-awake',
    ]);

    await tester.tap(find.text('Parar espelhamento (Ctrl+M)'));
    await tester.pumpAndSettle();

    expect(mirror.isRunning, isFalse);
    expect(runner.lastHandle?.killed, isTrue);
  });

  testWidgets('lists captures in history and saves settings', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('droidshot_hist_cfg_');
    addTearDown(() async {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      try {
        tempDir.deleteSync(recursive: true);
      } on FileSystemException {
        // Windows pode manter handle de Image.file aberto brevemente no teardown.
      }
    });

    final capturesDir = Directory('${tempDir.path}/captures')..createSync();
    final settingsFile = File('${tempDir.path}/settings.json');

    final runner = _FakeRunner(_valid1x1Png);
    final devices = DevicesController(
      adb: AdbClient(runner: runner),
      watcher: DeviceWatcher(runner: runner),
    );
    final capture = CaptureController(
      devices: devices,
      adb: AdbClient(runner: runner),
      capturesDirectory: capturesDir,
    );
    final mirror = MirrorController(
      devices: devices,
      runner: MirrorRunner(runner: runner),
    );
    final history = HistoryController(capture: capture);
    final settings = SettingsController(
      devices: devices,
      capture: capture,
      mirror: mirror,
      history: history,
      store: SettingsStore(file: settingsFile),
      checker: ToolChecker(runner: runner),
    );

    addTearDown(() {
      history.dispose();
      mirror.dispose();
      capture.dispose();
      devices.dispose();
    });

    await tester.pumpWidget(
      DroidshotApp(
        devices: devices,
        capture: capture,
        mirror: mirror,
        history: history,
        settings: settings,
        autoWatch: false,
      ),
    );
    await tester.pumpAndSettle();

    // Captura um screenshot para aparecer no Histórico
    await tester.runAsync(() => capture.takeScreenshot());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Histórico'));
    await tester.runAsync(() => history.refresh());
    await tester.pumpAndSettle();

    expect(find.text('Histórico (1)'), findsOneWidget);
    expect(find.text('pixel-8'), findsOneWidget);

    await tester.tap(find.text('Config.'));
    await tester.pumpAndSettle();

    expect(find.text('Testar ferramentas'), findsOneWidget);
    await tester.runAsync(() => settings.save(settings.settings));
    await tester.pumpAndSettle();

    expect(settingsFile.existsSync(), isTrue);
  });

  testWidgets('starts and stops screen recording on Capturar tab', (
    tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('droidshot_rec_test_');
    addTearDown(() => tempDir.deleteSync(recursive: true));

    final runner = _FakeRunner(Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]));
    final devices = DevicesController(adb: AdbClient(runner: runner));
    final capture = CaptureController(
      devices: devices,
      adb: AdbClient(runner: runner),
      recorder: RecordingRunner(runner: runner),
      capturesDirectory: tempDir,
    );
    final mirror = MirrorController(
      devices: devices,
      runner: MirrorRunner(runner: runner),
    );
    addTearDown(() {
      mirror.dispose();
      capture.dispose();
      devices.dispose();
    });

    await tester.pumpWidget(
      DroidshotApp(
        devices: devices,
        capture: capture,
        mirror: mirror,
        autoWatch: false,
      ),
    );
    await tester.runAsync(() => devices.refreshDevices());
    await tester.pumpAndSettle();

    await tester.runAsync(() => capture.toggleRecording());
    await tester.pumpAndSettle();

    expect(capture.isRecording, isTrue);
    expect(find.text('Parar Gravação (Ctrl+R)'), findsOneWidget);

    await tester.runAsync(() => capture.toggleRecording());
    await tester.pumpAndSettle();

    expect(capture.isRecording, isFalse);
    expect(find.text('Gravar Tela (Ctrl+R)'), findsOneWidget);
  });
}
