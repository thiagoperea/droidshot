import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:test/test.dart';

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
  group('MirrorRunner', () {
    test('starts scrcpy with settings args, captures logs and stops cleanly', () async {
      final handle = _FakeProcessHandle();
      List<String>? capturedArgs;

      final runner = MirrorRunner(
        runner: _FakeRunner((exe, args) async {
          expect(exe, 'scrcpy');
          capturedArgs = args;
          return handle;
        }),
      );

      final session = await runner.start(
        'R58M123',
        MirrorSettings.presets['Demo']!,
      );

      expect(capturedArgs, [
        '-s',
        'R58M123',
        '--max-size=1280',
        '--show-touches',
        '--stay-awake',
      ]);

      handle.stderrController.add(utf8.encode('INFO: scrcpy started\n'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(session.recentLogs, contains('INFO: scrcpy started'));

      await session.stop();
      expect(handle.killed, isTrue);
      expect(await session.exitCode, 0);
    });

    test('throws ScrcpyException when scrcpy executable is missing', () async {
      final runner = MirrorRunner(
        executable: 'scrcpy-missing',
        runner: _FakeRunner((_, _) async {
          throw const ProcessException('scrcpy-missing', []);
        }),
      );

      expect(
        () => runner.start('R58M123', const MirrorSettings()),
        throwsA(isA<ScrcpyException>()),
      );
    });
  });
}
