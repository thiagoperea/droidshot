import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/foundation.dart';

import 'capture_controller.dart';
import 'devices_controller.dart';
import 'history_controller.dart';
import 'mirror_controller.dart';

/// Carrega, salva e aplica configurações do app nos controllers ativos.
class SettingsController extends ChangeNotifier {
  SettingsController({
    required this.devices,
    required this.capture,
    required this.mirror,
    required this.history,
    SettingsStore? store,
    ToolChecker? checker,
  }) : _store = store ?? SettingsStore(),
       _checker = checker ?? const ToolChecker();

  final DevicesController devices;
  final CaptureController capture;
  final MirrorController mirror;
  final HistoryController history;
  final SettingsStore _store;
  final ToolChecker _checker;

  AppSettings _settings = const AppSettings();
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isCheckingTools = false;
  ToolStatus? _adbStatus;
  ToolStatus? _scrcpyStatus;

  AppSettings get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isCheckingTools => _isCheckingTools;
  ToolStatus? get adbStatus => _adbStatus;
  ToolStatus? get scrcpyStatus => _scrcpyStatus;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();

    try {
      _settings = await _store.load();
      await _applyToControllers(_settings, applyPreset: true);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> save(AppSettings next) async {
    _isSaving = true;
    notifyListeners();

    try {
      await _store.save(next);
      final presetChanged = next.defaultPresetName != _settings.defaultPresetName;
      _settings = next;
      await _applyToControllers(next, applyPreset: presetChanged);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> saveDefaultPreset(String presetName) async {
    if (_settings.defaultPresetName == presetName) return;
    final next = _settings.copyWith(defaultPresetName: presetName);
    _settings = next;
    await _store.save(next);
    notifyListeners();
  }

  Future<void> checkTools({String? adbPath, String? scrcpyPath}) async {
    _isCheckingTools = true;
    notifyListeners();

    try {
      final adb = (adbPath?.trim().isNotEmpty ?? false)
          ? adbPath!.trim()
          : _settings.effectiveAdbPath;
      final scrcpy = (scrcpyPath?.trim().isNotEmpty ?? false)
          ? scrcpyPath!.trim()
          : _settings.effectiveScrcpyPath;

      final results = await Future.wait([
        _checker.checkAdb(adb),
        _checker.checkScrcpy(scrcpy),
      ]);
      _adbStatus = results[0];
      _scrcpyStatus = results[1];
    } finally {
      _isCheckingTools = false;
      notifyListeners();
    }
  }

  Future<void> _applyToControllers(
    AppSettings next, {
    required bool applyPreset,
  }) async {
    final targetDir = CaptureFiles.resolveDirectory(next.effectiveOutputDir);
    capture.updateConfig(
      adbExecutable: next.effectiveAdbPath,
      scrcpyExecutable: next.effectiveScrcpyPath,
      directory: targetDir,
    );
    mirror.updateScrcpyExecutable(next.effectiveScrcpyPath);
    if (applyPreset) {
      mirror.applyPreset(next.defaultPresetName);
    }
    await devices.updateAdbExecutable(next.effectiveAdbPath);
    await history.refresh();
  }
}
