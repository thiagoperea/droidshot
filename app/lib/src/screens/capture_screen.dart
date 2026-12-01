import 'dart:io';

import 'package:flutter/material.dart';

import '../state/capture_controller.dart';
import '../state/devices_controller.dart';

class CaptureScreen extends StatelessWidget {
  const CaptureScreen({
    super.key,
    required this.devices,
    required this.capture,
    required this.onScreenshot,
  });

  final DevicesController devices;
  final CaptureController capture;
  final VoidCallback onScreenshot;

  Future<void> _openCapturesFolder() async {
    final dir = capture.capturesDirectory;
    await dir.create(recursive: true);
    if (Platform.isWindows) {
      await Process.start('explorer', [dir.path]);
    } else if (Platform.isMacOS) {
      await Process.start('open', [dir.path]);
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [dir.path]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listenable = Listenable.merge([devices, capture]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final error = capture.errorMessage ?? devices.errorMessage;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: capture.canCapture ? onScreenshot : null,
                    icon: capture.isCapturing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.camera_alt_outlined),
                    label: Text(
                      capture.isCapturing
                          ? 'Capturando...'
                          : 'Tirar Screenshot (Ctrl+S)',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _openCapturesFolder,
                    icon: const Icon(Icons.folder_open_outlined),
                    label: const Text('Abrir pasta'),
                  ),
                  Text(
                    capture.capturesDirectory.path,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              if (error != null) ...[
                const SizedBox(height: 16),
                MaterialBanner(
                  content: Text(error),
                  leading: Icon(
                    Icons.error_outline,
                    color: theme.colorScheme.error,
                  ),
                  actions: [
                    TextButton(
                      onPressed: devices.refreshDevices,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Expanded(
                child: _PreviewPanel(
                  file: capture.lastScreenshot,
                  hasReadyDevice: devices.hasReadyDevice,
                  hasSelection: devices.selectedDevice?.isReady ?? false,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PreviewPanel extends StatelessWidget {
  const _PreviewPanel({
    required this.file,
    required this.hasReadyDevice,
    required this.hasSelection,
  });

  final File? file;
  final bool hasReadyDevice;
  final bool hasSelection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: file != null
          ? Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Image.file(file!, fit: BoxFit.contain),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Text(
                    file!.path,
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.photo_camera_back_outlined,
                      size: 48,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      !hasReadyDevice
                          ? 'Conecte um aparelho Android com Depuração USB ativada.'
                          : !hasSelection
                          ? 'Selecione um aparelho na barra superior.'
                          : 'Pronto. Clique em "Tirar Screenshot" ou pressione Ctrl+S.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
