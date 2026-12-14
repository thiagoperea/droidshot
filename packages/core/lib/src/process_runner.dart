import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'windows_process.dart';

class CommandResult {
  const CommandResult({
    required this.exitCode,
    required this.stdoutBytes,
    required this.stderr,
  });

  final int exitCode;
  final Uint8List stdoutBytes;
  final String stderr;

  String get stdoutText => utf8.decode(stdoutBytes, allowMalformed: true);
}

abstract interface class ProcessHandle {
  Stream<List<int>> get stdout;
  Stream<List<int>> get stderr;
  Future<int> get exitCode;
  Future<bool> interrupt();
  bool kill();
}

abstract interface class ProcessRunner {
  Future<CommandResult> run(String executable, List<String> arguments);
  Future<ProcessHandle> start(String executable, List<String> arguments);
}

class _SystemProcessHandle implements ProcessHandle {
  _SystemProcessHandle(this._process);

  final Process _process;

  @override
  Stream<List<int>> get stdout => _process.stdout;

  @override
  Stream<List<int>> get stderr => _process.stderr;

  @override
  Future<int> get exitCode => _process.exitCode;

  @override
  Future<bool> interrupt() async {
    if (Platform.isWindows) {
      return sendWindowsCtrlC(_process.pid);
    }
    return _process.kill(ProcessSignal.sigint);
  }

  @override
  bool kill() => _process.kill();
}

class SystemProcessRunner implements ProcessRunner {
  const SystemProcessRunner();

  @override
  Future<CommandResult> run(String executable, List<String> arguments) async {
    final result = await Process.run(
      executable,
      arguments,
      stdoutEncoding: null,
      stderrEncoding: utf8,
    );
    final rawOut = result.stdout;
    final bytes = switch (rawOut) {
      Uint8List b => b,
      List<int> list => Uint8List.fromList(list),
      _ => Uint8List(0),
    };
    return CommandResult(
      exitCode: result.exitCode,
      stdoutBytes: bytes,
      stderr: (result.stderr ?? '').toString(),
    );
  }

  @override
  Future<ProcessHandle> start(String executable, List<String> arguments) async {
    final process = await Process.start(executable, arguments);
    process.stdin.close().catchError((_) {});
    return _SystemProcessHandle(process);
  }
}
