import 'dart:async';
import 'dart:io';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:flutter/foundation.dart';

import 'devices_controller.dart';

class CaptureController extends ChangeNotifier {
  CaptureController({
    required this.devices,
    AdbClient? adb,
    RecordingRunner? recorder,
    CaptureFiles? captureFiles,
    Directory? capturesDirectory,
  }) : _adb = adb ?? const AdbClient(),
       _recorder = recorder ?? const RecordingRunner(),
       _captureFiles = captureFiles ?? const CaptureFiles(),
       capturesDirectory = capturesDirectory ?? CaptureFiles.defaultDirectory() {
    devices.addListener(_onDevicesChanged);
  }

  final DevicesController devices;
  AdbClient _adb;
  RecordingRunner _recorder;
  final CaptureFiles _captureFiles;
  Directory capturesDirectory;

  bool _isCapturing = false;
  bool _isStoppingRecording = false;
  File? _lastScreenshot;
  File? _lastRecording;
  File? _lastCapture;
  RecordingSession? _recordingSession;
  String? _errorMessage;

  bool get isCapturing => _isCapturing;
  bool get isRecording => _recordingSession != null;
  bool get isStoppingRecording => _isStoppingRecording;
  DateTime? get recordingStartedAt => _recordingSession?.startedAt;
  File? get lastScreenshot => _lastScreenshot;
  File? get lastRecording => _lastRecording;
  File? get lastCapture => _lastCapture;
  String? get errorMessage => _errorMessage;

  bool get canCapture =>
      !_isCapturing && (devices.selectedDevice?.isReady ?? false);

  bool get canRecord =>
      !_isCapturing &&
      !_isStoppingRecording &&
      (isRecording || (devices.selectedDevice?.isReady ?? false));

  void _onDevicesChanged() {
    notifyListeners();
  }

  void updateConfig({
    String? adbExecutable,
    String? scrcpyExecutable,
    Directory? directory,
  }) {
    var changed = false;
    if (adbExecutable != null && _adb.executable != adbExecutable) {
      _adb = AdbClient(executable: adbExecutable, runner: _adb.runner);
      changed = true;
    }
    if (scrcpyExecutable != null &&
        _recorder.executable != scrcpyExecutable) {
      _recorder = RecordingRunner(
        executable: scrcpyExecutable,
        runner: _recorder.runner,
      );
      changed = true;
    }
    if (directory != null && capturesDirectory.path != directory.path) {
      capturesDirectory = directory;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<File?> takeScreenshot() async {
    final device = devices.selectedDevice;
    if (device == null || !device.isReady || _isCapturing) return null;

    _isCapturing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final bytes = await _adb.screencap(device.serial);
      final file = await _captureFiles.saveScreenshot(
        directory: capturesDirectory,
        device: device,
        pngBytes: bytes,
      );
      _lastScreenshot = file;
      _lastCapture = file;
      return file;
    } on AdbException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (e) {
      _errorMessage = 'Erro ao salvar screenshot: $e';
      return null;
    } finally {
      _isCapturing = false;
      notifyListeners();
    }
  }

  /// Inicia ou finaliza a gravação de tela via `scrcpy`.
  /// Retorna o arquivo salvo ao parar a gravação, ou `null` ao iniciar/falhar.
  Future<File?> toggleRecording() async {
    if (_isStoppingRecording) return null;

    if (_recordingSession != null) {
      final session = _recordingSession!;
      _isStoppingRecording = true;
      _errorMessage = null;
      notifyListeners();

      try {
        final file = await session.stop();
        _recordingSession = null;
        if (await file.exists()) {
          _lastRecording = file;
          _lastCapture = file;
          return file;
        }
        return null;
      } catch (e) {
        _recordingSession = null;
        _errorMessage = 'Erro ao finalizar gravação: $e';
        return null;
      } finally {
        _isStoppingRecording = false;
        notifyListeners();
      }
    }

    final device = devices.selectedDevice;
    if (device == null || !device.isReady || _isCapturing) return null;

    _errorMessage = null;
    try {
      final outputFile = await _captureFiles.prepareRecordingFile(
        directory: capturesDirectory,
        device: device,
      );
      final session = await _recorder.start(device.serial, outputFile);
      _recordingSession = session;
      notifyListeners();

      unawaited(
        session.exitCode.then((code) {
          if (_recordingSession != session) return;
          _recordingSession = null;
          if (code != 0 && !_isStoppingRecording) {
            final details = session.recentLogs.isNotEmpty
                ? ' (${session.recentLogs.last})'
                : '';
            _errorMessage = 'Gravação encerrada com erro (código $code)$details';
          }
          notifyListeners();
        }),
      );
      return null;
    } on ScrcpyException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = 'Erro ao iniciar gravação: $e';
      notifyListeners();
      return null;
    }
  }

  @override
  void dispose() {
    final session = _recordingSession;
    _recordingSession = null;
    if (session != null) {
      unawaited(session.stop());
    }
    devices.removeListener(_onDevicesChanged);
    super.dispose();
  }
}
