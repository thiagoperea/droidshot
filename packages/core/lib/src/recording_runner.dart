import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'mirror_runner.dart';
import 'process_runner.dart';

/// Sessão ativa de gravação de tela executada pelo `scrcpy`.
class RecordingSession {
  RecordingSession._({
    required this.serial,
    required this.outputFile,
    required this.startedAt,
    required ProcessHandle handle,
  }) : _handle = handle {
    _stdoutSub = handle.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(_pushLog, onError: (_) {});
    _stderrSub = handle.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(_pushLog, onError: (_) {});

    exitCode = handle.exitCode.whenComplete(() {
      unawaited(_stdoutSub.cancel());
      unawaited(_stderrSub.cancel());
    });
  }

  final String serial;
  final File outputFile;
  final DateTime startedAt;
  final ProcessHandle _handle;
  late final StreamSubscription<String> _stdoutSub;
  late final StreamSubscription<String> _stderrSub;
  late final Future<int> exitCode;

  final List<String> _recentLogs = <String>[];
  static const _maxLogs = 20;

  List<String> get recentLogs => List.unmodifiable(_recentLogs);

  void _pushLog(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return;
    _recentLogs.add(trimmed);
    if (_recentLogs.length > _maxLogs) {
      _recentLogs.removeAt(0);
    }
  }

  /// Finaliza a gravação enviando interrupção graciosa (`Ctrl+C` / `SIGINT`)
  /// para que o `scrcpy` feche o cabeçalho do `.mkv` sem corromper o arquivo.
  Future<File> stop() async {
    final interrupted = await _handle.interrupt();
    if (!interrupted) {
      _handle.kill();
    }
    try {
      await exitCode.timeout(const Duration(seconds: 5));
    } on TimeoutException {
      _handle.kill();
    }
    return outputFile;
  }
}

/// Inicia gravações de tela em `.mkv` usando `scrcpy --no-window --record`.
class RecordingRunner {
  const RecordingRunner({
    this.executable = 'scrcpy',
    this.runner = const SystemProcessRunner(),
  });

  final String executable;
  final ProcessRunner runner;

  List<String> buildArgs(String serial, String outputPath) => [
    '-s',
    serial,
    '--no-window',
    '--record=$outputPath',
  ];

  Future<RecordingSession> start(String serial, File outputFile) async {
    final args = buildArgs(serial, outputFile.path);
    try {
      final handle = await runner.start(executable, args);
      return RecordingSession._(
        serial: serial,
        outputFile: outputFile,
        startedAt: DateTime.now(),
        handle: handle,
      );
    } on ProcessException {
      throw ScrcpyException(
        'Executavel "$executable" nao encontrado. Instale o scrcpy e adicione ao PATH.',
      );
    }
  }
}
