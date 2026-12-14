import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

final _k32 = DynamicLibrary.open('kernel32.dll');

final _getConsoleProcessList = _k32.lookupFunction<
    Uint32 Function(Pointer<Uint32>, Uint32),
    int Function(Pointer<Uint32>, int)>('GetConsoleProcessList');

final _freeConsole =
    _k32.lookupFunction<Int32 Function(), int Function()>('FreeConsole');

final _attachConsole =
    _k32.lookupFunction<Int32 Function(Uint32), int Function(int)>(
        'AttachConsole');

final _setCtrlHandler = _k32.lookupFunction<
    Int32 Function(Pointer<Void>, Int32),
    int Function(Pointer<Void>, int)>('SetConsoleCtrlHandler');

final _generateCtrlEvent = _k32.lookupFunction<
    Int32 Function(Uint32, Uint32),
    int Function(int, int)>('GenerateConsoleCtrlEvent');

Future<void> _ctrlCQueue = Future<void>.value();

bool _hasConsole() {
  final buf = calloc<Uint32>();
  try {
    return _getConsoleProcessList(buf, 1) != 0;
  } finally {
    calloc.free(buf);
  }
}

/// Envia `CTRL_C_EVENT` ao console do processo [pid] no Windows para finalizar
/// gravações do `scrcpy` sem corromper o arquivo `.mkv`/`.mp4`.
Future<bool> sendWindowsCtrlC(int pid) {
  final done = _ctrlCQueue.then((_) => _sendNow(pid));
  _ctrlCQueue = done.then((_) {}, onError: (_) {});
  return done;
}

Future<bool> _sendNow(int pid) async {
  if (!Platform.isWindows) return false;
  if (!_hasConsole()) {
    return _ctrlCViaFfi(pid);
  }
  return _ctrlCViaHelper(pid);
}

Future<bool> _ctrlCViaFfi(int pid) async {
  _setCtrlHandler(nullptr, 1);
  try {
    _freeConsole();
    if (_attachConsole(pid) == 0) return false;
    final sent = _generateCtrlEvent(0, 0) != 0;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _freeConsole();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return sent;
  } finally {
    _setCtrlHandler(nullptr, 0);
  }
}

const _ctrlCHelper = r'''
Add-Type -Namespace W -Name K -MemberDefinition @"
[DllImport("kernel32.dll")] public static extern bool FreeConsole();
[DllImport("kernel32.dll")] public static extern bool AttachConsole(uint pid);
[DllImport("kernel32.dll")] public static extern bool SetConsoleCtrlHandler(IntPtr h, bool add);
[DllImport("kernel32.dll")] public static extern bool GenerateConsoleCtrlEvent(uint e, uint g);
"@
[W.K]::FreeConsole() | Out-Null
if (-not [W.K]::AttachConsole([uint32]$args[0])) { exit 2 }
[W.K]::SetConsoleCtrlHandler([IntPtr]::Zero, $true) | Out-Null
[W.K]::GenerateConsoleCtrlEvent(0, 0) | Out-Null
Start-Sleep -Milliseconds 400
[W.K]::FreeConsole() | Out-Null
''';

Future<bool> _ctrlCViaHelper(int pid) async {
  final root = Platform.environment['SystemRoot'] ?? r'C:\Windows';
  final ps = '$root\\System32\\WindowsPowerShell\\v1.0\\powershell.exe';
  final exe = File(ps).existsSync() ? ps : 'powershell';

  final proc = await Process.start(exe, [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    '& { $_ctrlCHelper } $pid',
  ]);
  unawaited(proc.stdout.drain<void>());
  unawaited(proc.stderr.drain<void>());
  try {
    return await proc.exitCode.timeout(const Duration(seconds: 10)) == 0;
  } on TimeoutException {
    proc.kill();
    return false;
  }
}
