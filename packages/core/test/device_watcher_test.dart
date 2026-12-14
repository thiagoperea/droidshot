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

List<int> _frame(String payload) {
  final body = utf8.encode(payload);
  final header = body.length.toRadixString(16).padLeft(4, '0');
  return [...utf8.encode(header), ...body];
}

void main() {
  group('TrackFrameDecoder', () {
    test('reassembles fragmented frames across chunks', () {
      final decoder = TrackFrameDecoder();
      final bytes = _frame('emulator-5554 device model:Pixel_8\n');

      final firstHalf = bytes.sublist(0, 7);
      final secondHalf = bytes.sublist(7);

      expect(decoder.add(firstHalf), isEmpty);
      expect(decoder.add(secondHalf), ['emulator-5554 device model:Pixel_8\n']);
    });

    test('handles empty frame representing zero devices', () {
      final decoder = TrackFrameDecoder();
      expect(decoder.add(utf8.encode('0000')), ['']);
    });

    test('throws FormatException on invalid hex length header', () {
      final decoder = TrackFrameDecoder();
      expect(() => decoder.add(utf8.encode('ZZZZ')), throwsFormatException);
    });

    test('normalizes Windows CRLF in payload without breaking frame length', () {
      final decoder = TrackFrameDecoder();
      const logicalPayload =
          '018a1ef device model:Mi_A2\n100.90.1.1:5555 device model:S21\n';
      final header =
          utf8.encode(logicalPayload).length.toRadixString(16).padLeft(4, '0');
      final windowsBytes = utf8.encode(
        '$header${logicalPayload.replaceAll('\n', '\r\n')}',
      );

      // Divide exatamente entre \r e \n do primeiro line ending
      final crIndex = windowsBytes.indexOf(0x0D);
      final part1 = windowsBytes.sublist(0, crIndex + 1);
      final part2 = windowsBytes.sublist(crIndex + 1);

      expect(decoder.add(part1), isEmpty);
      expect(decoder.add(part2), [logicalPayload]);
    });
  });

  group('DeviceWatcher', () {
    test('emits updated device lists and deduplicates identical frames', () async {
      final handle = _FakeProcessHandle();
      final watcher = DeviceWatcher(
        runner: _FakeRunner((exe, args) async {
          expect(exe, 'adb');
          expect(args, ['track-devices', '-l']);
          return handle;
        }),
      );

      final events = <List<Device>>[];
      final sub = watcher.watch().listen(events.add);

      handle.stdoutController.add(
        _frame('emulator-5554 device model:Pixel_8\n'),
      );
      handle.stdoutController.add(
        _frame('emulator-5554 device model:Pixel_8\n'),
      );
      handle.stdoutController.add(_frame(''));

      await Future<void>.delayed(const Duration(milliseconds: 30));
      await sub.cancel();

      expect(handle.killed, isTrue);
      expect(events, hasLength(2));
      expect(events[0].single.serial, 'emulator-5554');
      expect(events[0].single.state, DeviceState.ready);
      expect(events[1], isEmpty);
    });

    test('emits AdbException when adb executable is missing', () async {
      final watcher = DeviceWatcher(
        executable: 'adb-missing',
        runner: _FakeRunner((_, _) async {
          throw const ProcessException('adb-missing', ['track-devices', '-l']);
        }),
      );

      await expectLater(watcher.watch(), emitsError(isA<AdbException>()));
    });
  });
}
