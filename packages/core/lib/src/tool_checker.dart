import 'dart:io';

import 'process_runner.dart';

class ToolStatus {
  const ToolStatus({
    required this.available,
    required this.summary,
    this.resolvedPath,
  });

  final bool available;
  final String summary;
  final String? resolvedPath;
}

/// Verifica disponibilidade, versão e caminho de `adb` e `scrcpy`.
class ToolChecker {
  const ToolChecker({this.runner = const SystemProcessRunner()});

  final ProcessRunner runner;

  Future<ToolStatus> checkAdb(String executable) {
    return _check(
      executable,
      const ['version'],
      versionPattern: RegExp(r'version\s+([^\s]+)', caseSensitive: false),
    );
  }

  Future<ToolStatus> checkScrcpy(String executable) {
    return _check(
      executable,
      const ['--version'],
      versionPattern: RegExp(r'scrcpy\s+([^\s]+)', caseSensitive: false),
    );
  }

  Future<ToolStatus> _check(
    String executable,
    List<String> args, {
    required RegExp versionPattern,
  }) async {
    try {
      final result = await runner.run(executable, args);
      if (result.exitCode != 0) {
        final err = result.stderr.trim();
        return ToolStatus(
          available: false,
          summary: err.isEmpty ? 'Erro (código ${result.exitCode})' : err,
        );
      }
      final firstLine = result.stdoutText
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .firstWhere((line) => line.isNotEmpty, orElse: () => '');

      final match = versionPattern.firstMatch(firstLine);
      final summary = match != null
          ? 'Versão ${match.group(1)}'
          : (firstLine.isEmpty ? 'Disponível' : firstLine);

      final resolvedPath = await _resolveExecutablePath(executable);
      return ToolStatus(
        available: true,
        summary: summary,
        resolvedPath: resolvedPath,
      );
    } on ProcessException {
      return ToolStatus(
        available: false,
        summary: 'Não encontrado ($executable)',
      );
    }
  }

  Future<String?> _resolveExecutablePath(String executable) async {
    final trimmed = executable.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.contains('/') || trimmed.contains(r'\')) {
      final file = File(trimmed);
      if (await file.exists()) return file.absolute.path;
      return trimmed;
    }

    try {
      final locator = Platform.isWindows ? 'where' : 'which';
      final result = await runner.run(locator, [trimmed]);
      if (result.exitCode == 0) {
        final line = result.stdoutText
            .split(RegExp(r'\r?\n'))
            .map((l) => l.trim())
            .firstWhere((l) => l.isNotEmpty, orElse: () => '');
        if (line.isNotEmpty) return line;
      }
    } catch (_) {
      // Ignora erro de lookup se PATH não estiver acessível.
    }
    return null;
  }
}
