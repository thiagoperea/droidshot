import 'dart:io';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:flutter/foundation.dart';

import 'devices_controller.dart';

class CaptureController extends ChangeNotifier {
  CaptureController({
    required this.devices,
    AdbClient? adb,
    CaptureFiles? captureFiles,
    Directory? capturesDirectory,
  }) : _adb = adb ?? const AdbClient(),
       _captureFiles = captureFiles ?? const CaptureFiles(),
       capturesDirectory = capturesDirectory ?? CaptureFiles.defaultDirectory() {
    devices.addListener(_onDevicesChanged);
  }

  final DevicesController devices;
  AdbClient _adb;
  final CaptureFiles _captureFiles;
  Directory capturesDirectory;

  bool _isCapturing = false;
  File? _lastScreenshot;
  String? _errorMessage;

  bool get isCapturing => _isCapturing;
  File? get lastScreenshot => _lastScreenshot;
  String? get errorMessage => _errorMessage;

  bool get canCapture =>
      !_isCapturing && (devices.selectedDevice?.isReady ?? false);

  void _onDevicesChanged() {
    notifyListeners();
  }

  void updateConfig({String? adbExecutable, Directory? directory}) {
    var changed = false;
    if (adbExecutable != null && _adb.executable != adbExecutable) {
      _adb = AdbClient(executable: adbExecutable, runner: _adb.runner);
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

  @override
  void dispose() {
    devices.removeListener(_onDevicesChanged);
    super.dispose();
  }
}
