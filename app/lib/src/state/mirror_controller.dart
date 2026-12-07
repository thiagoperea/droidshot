import 'dart:async';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/foundation.dart';

import 'devices_controller.dart';

class MirrorController extends ChangeNotifier {
  MirrorController({
    required this.devices,
    MirrorRunner? runner,
    MirrorSettings initialSettings = const MirrorSettings(),
  }) : _runner = runner ?? const MirrorRunner(),
       _settings = initialSettings {
    devices.addListener(_onDevicesChanged);
  }

  final DevicesController devices;
  MirrorRunner _runner;
  ValueChanged<String>? onPresetApplied;

  MirrorSettings _settings;
  MirrorSession? _session;
  bool _isStarting = false;
  bool _stoppingByUser = false;
  String? _errorMessage;

  MirrorSettings get settings => _settings;
  bool get isStarting => _isStarting;
  bool get isRunning => _session != null;
  String? get activeSerial => _session?.serial;
  String? get errorMessage => _errorMessage;

  bool get canStart =>
      !_isStarting && !isRunning && (devices.selectedDevice?.isReady ?? false);

  String? get activePresetName {
    for (final entry in MirrorSettings.presets.entries) {
      if (entry.value == _settings) return entry.key;
    }
    return null;
  }

  String get commandPreview {
    final serial = devices.selectedDevice?.serial ?? '<serial>';
    return _settings.commandLine(serial, scrcpy: _runner.executable);
  }

  void _onDevicesChanged() {
    notifyListeners();
  }

  void updateScrcpyExecutable(String executable) {
    if (_runner.executable == executable) return;
    _runner = MirrorRunner(executable: executable, runner: _runner.runner);
    notifyListeners();
  }

  void updateSettings(MirrorSettings next) {
    if (next == _settings) return;
    _settings = next;
    _errorMessage = null;
    notifyListeners();
  }

  void applyPreset(String presetName) {
    final preset = MirrorSettings.presets[presetName];
    if (preset == null) return;
    updateSettings(preset);
    onPresetApplied?.call(presetName);
  }

  Future<bool> toggleMirror() async {
    if (isRunning) {
      await stopMirror();
      return false;
    }
    return startMirror();
  }

  Future<bool> startMirror() async {
    final device = devices.selectedDevice;
    if (device == null || !device.isReady || _isStarting || isRunning) {
      return false;
    }

    _isStarting = true;
    _stoppingByUser = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await _runner.start(device.serial, _settings);
      _session = session;
      unawaited(_watchSessionExit(session));
      return true;
    } on ScrcpyException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Erro ao iniciar espelhamento: $e';
      return false;
    } finally {
      _isStarting = false;
      notifyListeners();
    }
  }

  Future<void> _watchSessionExit(MirrorSession session) async {
    final code = await session.exitCode;
    if (_session != session) return;

    _session = null;
    if (!_stoppingByUser && code != 0) {
      final detail = session.recentLogs.isEmpty
          ? 'scrcpy encerrou com codigo $code.'
          : session.recentLogs.last;
      _errorMessage = detail;
    }
    _stoppingByUser = false;
    notifyListeners();
  }

  Future<void> stopMirror() async {
    final session = _session;
    if (session == null) return;

    _stoppingByUser = true;
    _session = null;
    notifyListeners();

    await session.stop();
  }

  @override
  void dispose() {
    devices.removeListener(_onDevicesChanged);
    final session = _session;
    _session = null;
    if (session != null) {
      _stoppingByUser = true;
      unawaited(session.stop());
    }
    super.dispose();
  }
}
