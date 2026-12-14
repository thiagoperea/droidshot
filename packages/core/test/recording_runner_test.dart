import 'dart:async';
import 'dart:io';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:test/test.dart';

class _FakeRecordingHandle implements ProcessHandle {
  final stdoutController = StreamController<List<int>>();
  final stderrController = StreamController<List<int>>();
  final exitCompleter = Completer<int>();
  bool interrupted = false;
  bool killed = false;

  @override
  Stream<List<int>> get stdout => stdoutController.stream;

  @override
  Stream<List<int>> get stderr => stderrController.stream;

  @override
  Future<int> get exitCode => exitCompleter.future;

  @override
  Future<bool> interrupt() async {
    interrupted = true;
    if (!stdoutController.isClosed) await stdoutController.close();
    if (!stderrController.isClosed) await stderrController.close();
    if (!exitCompleter.isCompleted) exitCompleter.complete(0);
    return true;
  }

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
  _FakeRunner(this.onStart);

  final Future<ProcessHandle> Function(String exe, List<String> args) onStart;

  @override
  Future<CommandResult> run(String executable, List<String> arguments) =>
      throw UnimplementedError();

  @override
  Future<ProcessHandle> start(String executable, List<String> arguments) =>
      onStart(executable, arguments);
}

void main() {
  test('RecordingRunner passa --no-window e --record e para com interrupt()', () async {
    final handle = _FakeRecordingHandle();
    String? capturedExe;
    List<String>? capturedArgs;

    final runner = RecordingRunner(
      executable: 'scrcpy',
      runner: _FakeRunner((exe, args) async {
        capturedExe = exe;
        capturedArgs = args;
        return handle;
      }),
    );

    final outFile = File('captures/2026-12-14_14-40-00_pixel-7.mkv');
    final session = await runner.start('ABC123', outFile);

    expect(capturedExe, 'scrcpy');
    expect(capturedArgs, [
      '-s',
      'ABC123',
      '--no-window',
      '--record=${outFile.path}',
    ]);

    final stoppedFile = await session.stop();
    expect(stoppedFile.path, outFile.path);
    expect(handle.interrupted, isTrue);
    expect(handle.killed, isFalse);
  });

  test('CaptureEntry reconhece videos .mkv e extrai deviceLabel', () {
    final entry = CaptureEntry(
      path: '/tmp/2026-12-14_14-40-00_pixel-7.mkv',
      fileName: '2026-12-14_14-40-00_pixel-7.mkv',
      modifiedAt: DateTime(2026, 12, 14, 14, 40),
      sizeBytes: 2048,
    );

    expect(entry.isVideo, isTrue);
    expect(entry.deviceLabel, 'pixel-7');
  });
}
