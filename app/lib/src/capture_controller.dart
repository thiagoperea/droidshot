import 'dart:io';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/foundation.dart';

class CaptureController extends ChangeNotifier {
  CaptureController({
    AdbClient? adb,
    CaptureFiles? captureFiles,
    Directory? capturesDirectory,
  }) : _adb = adb ?? const AdbClient(),
       _captureFiles = captureFiles ?? const CaptureFiles(),
       capturesDirectory = capturesDirectory ?? CaptureFiles.defaultDirectory();

  final AdbClient _adb;
  final CaptureFiles _captureFiles;
  final Directory capturesDirectory;

  List<Device> _devices = const [];
  String? _selectedSerial;
  bool _isLoadingDevices = false;
  bool _isCapturing = false;
  File? _lastScreenshot;
  String? _errorMessage;

  List<Device> get devices => _devices;
  bool get isLoadingDevices => _isLoadingDevices;
  bool get isCapturing => _isCapturing;
  File? get lastScreenshot => _lastScreenshot;
  String? get errorMessage => _errorMessage;

  Device? get selectedDevice {
    if (_selectedSerial == null) return null;
    for (final d in _devices) {
      if (d.serial == _selectedSerial) return d;
    }
    return null;
  }

  bool get canCapture =>
      !_isCapturing && (selectedDevice?.isReady ?? false);

  Future<void> refreshDevices() async {
    _isLoadingDevices = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _adb.listDevices();
      _devices = list;

      final current = selectedDevice;
      if (current == null || !current.isReady) {
        final ready = list.where((d) => d.isReady).toList();
        _selectedSerial = ready.length == 1 ? ready.first.serial : null;
      }
    } on AdbException catch (e) {
      _devices = const [];
      _selectedSerial = null;
      _errorMessage = e.message;
    } finally {
      _isLoadingDevices = false;
      notifyListeners();
    }
  }

  void selectDevice(String? serial) {
    _selectedSerial = serial;
    _errorMessage = null;
    notifyListeners();
  }

  Future<File?> takeScreenshot() async {
    final device = selectedDevice;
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
}
