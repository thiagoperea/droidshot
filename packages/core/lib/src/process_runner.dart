import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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

abstract interface class ProcessRunner {
  Future<CommandResult> run(String executable, List<String> arguments);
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
}
