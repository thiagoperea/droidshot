import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:droidshot_models/droidshot_models.dart';

import 'process_runner.dart';

class ScrcpyException implements Exception {
  const ScrcpyException(this.message);

  final String message;

  @override
  String toString() => 'ScrcpyException: $message';
}

/// Sessão ativa de espelhamento executada pelo `scrcpy`.
class MirrorSession {
  MirrorSession._({
    required this.serial,
    required this.settings,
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
  final MirrorSettings settings;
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

  Future<void> stop() async {
    _handle.kill();
    try {
      await exitCode.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      // Processo já recebeu kill; não bloqueia o fechamento da UI.
    }
  }
}

/// Inicia sessões de espelhamento usando `scrcpy`.
class MirrorRunner {
  const MirrorRunner({
    this.executable = 'scrcpy',
    this.runner = const SystemProcessRunner(),
  });

  final String executable;
  final ProcessRunner runner;

  Future<MirrorSession> start(String serial, MirrorSettings settings) async {
    final args = settings.toArgs(serial);
    try {
      final handle = await runner.start(executable, args);
      return MirrorSession._(
        serial: serial,
        settings: settings,
        handle: handle,
      );
    } on ProcessException {
      throw ScrcpyException(
        'Executavel "$executable" nao encontrado. Instale o scrcpy e adicione ao PATH.',
      );
    }
  }
}
