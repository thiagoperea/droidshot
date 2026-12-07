import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:droidshot_models/droidshot_models.dart';

import 'adb_client.dart';
import 'process_runner.dart';

/// Decodifica os quadros do `adb track-devices -l`.
///
/// Cada quadro vem precedido por 4 dígitos hexadecimais ASCII indicando o tamanho
/// em bytes do payload UTF-8. Como os chunks podem chegar fragmentados em qualquer
/// byte (e no Windows o `adb.exe` converte `\n` para `\r\n` no stdout), o buffer
/// normaliza `\r\n` -> `\n` e preserva o residual entre chamadas de [add].
class TrackFrameDecoder {
  Uint8List _carry = Uint8List(0);
  bool _pendingCr = false;

  List<String> add(List<int> chunk) {
    if (chunk.isEmpty) return const [];

    final normalized = _normalizeCrLf(chunk);
    if (normalized.isEmpty) return const [];

    final buf = _carry.isEmpty
        ? normalized
        : (BytesBuilder(copy: false)
                ..add(_carry)
                ..add(normalized))
              .takeBytes();

    final frames = <String>[];
    var offset = 0;

    while (buf.length - offset >= 4) {
      final size = _parseHexLength(buf, offset);
      if (buf.length - offset - 4 < size) break;

      final slice = Uint8List.sublistView(buf, offset + 4, offset + 4 + size);
      frames.add(utf8.decode(slice, allowMalformed: true));
      offset += 4 + size;
    }

    _carry = Uint8List.fromList(buf.sublist(offset));
    return frames;
  }

  Uint8List _normalizeCrLf(List<int> chunk) {
    final out = BytesBuilder(copy: false);
    for (final byte in chunk) {
      if (_pendingCr) {
        _pendingCr = false;
        if (byte == 0x0A) {
          out.addByte(0x0A);
          continue;
        }
        out.addByte(0x0D);
      }
      if (byte == 0x0D) {
        _pendingCr = true;
      } else {
        out.addByte(byte);
      }
    }
    return out.takeBytes();
  }

  static int _parseHexLength(Uint8List bytes, int offset) {
    var value = 0;
    for (var i = 0; i < 4; i++) {
      final c = bytes[offset + i];
      final int digit;
      if (c >= 0x30 && c <= 0x39) {
        digit = c - 0x30;
      } else if (c >= 0x61 && c <= 0x66) {
        digit = c - 0x61 + 10;
      } else if (c >= 0x41 && c <= 0x46) {
        digit = c - 0x41 + 10;
      } else {
        final raw = String.fromCharCodes(bytes.sublist(offset, offset + 4));
        throw FormatException('Cabeçalho track-devices inválido: "$raw"');
      }
      value = (value << 4) | digit;
    }
    return value;
  }
}

/// Acompanha mudanças de aparelhos em tempo real via `adb track-devices -l`.
class DeviceWatcher {
  const DeviceWatcher({
    this.executable = 'adb',
    this.runner = const SystemProcessRunner(),
    this.reconnectDelay = const Duration(seconds: 2),
    this.maxConsecutiveFailures = 5,
  });

  final String executable;
  final ProcessRunner runner;
  final Duration reconnectDelay;
  final int maxConsecutiveFailures;

  Stream<List<Device>> watch() {
    late final StreamController<List<Device>> controller;
    var cancelled = false;
    ProcessHandle? currentProcess;
    Completer<void>? sleepCompleter;

    Future<void> sleep(Duration delay) async {
      final c = sleepCompleter = Completer<void>();
      final timer = Timer(delay, () {
        if (!c.isCompleted) c.complete();
      });
      await c.future;
      timer.cancel();
    }

    Future<void> runLoop() async {
      var failures = 0;
      while (!cancelled) {
        var receivedFrame = false;
        try {
          final proc = currentProcess = await runner.start(executable, [
            'track-devices',
            '-l',
          ]);
          unawaited(proc.stderr.drain<void>().catchError((_) {}));

          if (cancelled) {
            proc.kill();
            return;
          }

          final decoder = TrackFrameDecoder();
          List<Device>? lastList;

          await for (final chunk in proc.stdout) {
            if (cancelled) break;
            for (final frame in decoder.add(chunk)) {
              receivedFrame = true;
              failures = 0;
              final devices = parseAdbDevices(frame);
              if (lastList != null && _sameDeviceList(lastList, devices)) {
                continue;
              }
              lastList = devices;
              if (!cancelled && !controller.isClosed) {
                controller.add(devices);
              }
            }
          }
        } on ProcessException {
          if (!cancelled && !controller.isClosed) {
            controller.addError(
              AdbException(
                'Executavel "$executable" nao encontrado. Instale o Android Platform-Tools e adicione ao PATH.',
              ),
            );
          }
          await controller.close();
          return;
        } catch (error, stack) {
          failures++;
          if (failures >= maxConsecutiveFailures) {
            if (!cancelled && !controller.isClosed) {
              controller.addError(
                AdbException('Falha ao monitorar aparelhos: $error'),
                stack,
              );
            }
            await controller.close();
            return;
          }
        } finally {
          final proc = currentProcess;
          currentProcess = null;
          proc?.kill();
        }

        if (cancelled) return;
        if (!receivedFrame) {
          failures++;
          if (failures >= maxConsecutiveFailures) {
            if (!controller.isClosed) {
              controller.addError(
                const AdbException(
                  'adb track-devices encerrou repetidamente sem responder.',
                ),
              );
            }
            await controller.close();
            return;
          }
        }

        await sleep(reconnectDelay);
      }
    }

    controller = StreamController<List<Device>>(
      onListen: () {
        unawaited(runLoop());
      },
      onCancel: () {
        cancelled = true;
        currentProcess?.kill();
        if (sleepCompleter != null && !sleepCompleter!.isCompleted) {
          sleepCompleter!.complete();
        }
      },
    );

    return controller.stream;
  }

  static bool _sameDeviceList(List<Device> a, List<Device> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
