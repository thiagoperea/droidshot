import 'dart:async';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/foundation.dart';

class DevicesController extends ChangeNotifier {
  DevicesController({AdbClient? adb, DeviceWatcher? watcher})
    : _adb = adb ?? const AdbClient(),
      _watcher = watcher ?? const DeviceWatcher();

  AdbClient _adb;
  DeviceWatcher _watcher;

  List<Device> _devices = const [];
  String? _selectedSerial;
  String? _rememberedSerial;
  bool _isLoading = false;
  bool _isWatching = false;
  String? _errorMessage;
  StreamSubscription<List<Device>>? _watchSub;

  List<Device> get devices => _devices;
  bool get isLoading => _isLoading;
  bool get isWatching => _isWatching;
  String? get errorMessage => _errorMessage;
  String? get rememberedSerial => _rememberedSerial;

  Device? get selectedDevice {
    if (_selectedSerial == null) return null;
    for (final d in _devices) {
      if (d.serial == _selectedSerial) return d;
    }
    return null;
  }

  bool get hasReadyDevice => _devices.any((d) => d.isReady);

  void startWatching() {
    if (_watchSub != null) return;
    _isWatching = true;
    _errorMessage = null;
    notifyListeners();

    _watchSub = _watcher.watch().listen(
      _applyDevices,
      onError: (Object error) {
        _watchSub = null;
        _isWatching = false;
        _errorMessage = error is AdbException ? error.message : '$error';
        notifyListeners();
      },
      onDone: () {
        _watchSub = null;
        _isWatching = false;
        notifyListeners();
      },
    );
  }

  Future<void> updateAdbExecutable(String executable) async {
    if (_adb.executable == executable) return;
    _adb = AdbClient(executable: executable, runner: _adb.runner);
    _watcher = DeviceWatcher(executable: executable, runner: _watcher.runner);
    if (_isWatching) {
      await retryWatching();
    } else {
      await refreshDevices();
    }
  }

  Future<void> retryWatching() async {
    await _watchSub?.cancel();
    _watchSub = null;
    await refreshDevices();
    startWatching();
  }

  Future<void> refreshDevices() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _adb.listDevices();
      _applyDevices(list);
    } on AdbException catch (e) {
      _devices = const [];
      _selectedSerial = null;
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectDevice(String? serial) {
    _selectedSerial = serial;
    if (serial != null) {
      _rememberedSerial = serial;
    }
    _errorMessage = null;
    notifyListeners();
  }

  void _applyDevices(List<Device> list) {
    _devices = list;
    _errorMessage = null;
    _selectedSerial = resolveSelectedSerial(
      devices: list,
      rememberedSerial: _rememberedSerial ?? _selectedSerial,
    );
    if (_selectedSerial != null) {
      _rememberedSerial = _selectedSerial;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _watchSub?.cancel();
    _watchSub = null;
    super.dispose();
  }
}
