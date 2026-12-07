import 'dart:io';

import 'package:droidshot_core/droidshot_core.dart';
import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/foundation.dart';

import 'capture_controller.dart';

/// Gerencia a listagem e remoção de screenshots salvos.
class HistoryController extends ChangeNotifier {
  HistoryController({
    required CaptureController capture,
    CaptureFiles? captureFiles,
  }) : _capture = capture,
       _captureFiles = captureFiles ?? const CaptureFiles() {
    _capture.addListener(_onCaptureChanged);
  }

  final CaptureController _capture;
  final CaptureFiles _captureFiles;

  List<CaptureEntry> _entries = const [];
  bool _isLoading = false;
  bool _disposed = false;
  String? _errorMessage;
  File? _lastSeenCapture;

  List<CaptureEntry> get entries => _entries;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Directory get directory => _capture.capturesDirectory;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void _onCaptureChanged() {
    final latest = _capture.lastScreenshot;
    if (latest != null && latest.path != _lastSeenCapture?.path) {
      _lastSeenCapture = latest;
      refresh();
    } else {
      _safeNotify();
    }
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      _entries = await _captureFiles.listCaptures(directory: directory);
    } catch (e) {
      _errorMessage = 'Erro ao listar capturas: $e';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> deleteEntry(CaptureEntry entry) async {
    try {
      await _captureFiles.deleteCapture(entry.path);
      _entries = _entries.where((e) => e.path != entry.path).toList();
      _safeNotify();
      return true;
    } catch (e) {
      _errorMessage = 'Erro ao excluir arquivo: $e';
      _safeNotify();
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _capture.removeListener(_onCaptureChanged);
    super.dispose();
  }
}
