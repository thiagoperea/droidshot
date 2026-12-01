import 'dart:io';
import 'dart:typed_data';

import 'package:droidshot_models/droidshot_models.dart';

import 'process_runner.dart';

class AdbException implements Exception {
  const AdbException(this.message);

  final String message;

  @override
  String toString() => 'AdbException: $message';
}

List<Device> parseAdbDevices(String output) {
  final devices = <Device>[];
  for (final rawLine in output.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty ||
        line.startsWith('List of devices') ||
        line.startsWith('* daemon')) {
      continue;
    }

    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) continue;

    final serial = parts[0];
    final state = DeviceState.fromAdb(parts[1]);
    String? model;
    String? product;

    for (final token in parts.skip(2)) {
      final sep = token.indexOf(':');
      if (sep <= 0) continue;
      final key = token.substring(0, sep);
      final value = token.substring(sep + 1);
      if (key == 'model') model = value;
      if (key == 'product') product = value;
    }

    devices.add(
      Device(serial: serial, state: state, model: model, product: product),
    );
  }
  return devices;
}

class AdbClient {
  const AdbClient({
    this.executable = 'adb',
    this.runner = const SystemProcessRunner(),
  });

  final String executable;
  final ProcessRunner runner;

  static const _pngHeader = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

  Future<List<Device>> listDevices() async {
    final result = await _run(['devices', '-l']);
    if (result.exitCode != 0) {
      throw AdbException(
        result.stderr.trim().isEmpty
            ? 'adb devices falhou (codigo ${result.exitCode}).'
            : result.stderr.trim(),
      );
    }
    return parseAdbDevices(result.stdoutText);
  }

  Future<Uint8List> screencap(String serial) async {
    final result = await _run(['-s', serial, 'exec-out', 'screencap', '-p']);
    if (result.exitCode != 0) {
      throw AdbException(
        result.stderr.trim().isEmpty
            ? 'Falha ao capturar tela do aparelho $serial.'
            : result.stderr.trim(),
      );
    }

    final bytes = result.stdoutBytes;
    if (!_isValidPng(bytes)) {
      throw const AdbException(
        'O adb nao retornou um PNG valido. Verifique se o aparelho esta pronto.',
      );
    }
    return bytes;
  }

  Future<CommandResult> _run(List<String> args) async {
    try {
      return await runner.run(executable, args);
    } on ProcessException {
      throw AdbException(
        'Executavel "$executable" nao encontrado. Instale o Android Platform-Tools e adicione ao PATH.',
      );
    }
  }

  static bool _isValidPng(Uint8List bytes) {
    if (bytes.length < _pngHeader.length) return false;
    for (var i = 0; i < _pngHeader.length; i++) {
      if (bytes[i] != _pngHeader[i]) return false;
    }
    return true;
  }
}
