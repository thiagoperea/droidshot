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
    this.onToggleRecording,
  });

  final DevicesController devices;
  final CaptureController capture;
  final VoidCallback onScreenshot;
  final VoidCallback? onToggleRecording;

  Future<void> _openCapturesFolder() async {
    final dir = capture.capturesDirectory;
    await dir.create(recursive: true);
    if (Platform.isWindows) {
      await Process.start(
        'explorer',
        [dir.path],
        mode: ProcessStartMode.detached,
      );
    } else if (Platform.isMacOS) {
      await Process.start('open', [dir.path], mode: ProcessStartMode.detached);
    } else if (Platform.isLinux) {
      await Process.start(
        'xdg-open',
        [dir.path],
        mode: ProcessStartMode.detached,
      );
    }
  }

  Future<void> _openFile(File file) async {
    if (Platform.isWindows) {
      await Process.start(
        'explorer',
        [file.path],
        mode: ProcessStartMode.detached,
      );
    } else if (Platform.isMacOS) {
      await Process.start('open', [file.path], mode: ProcessStartMode.detached);
    } else if (Platform.isLinux) {
      await Process.start(
        'xdg-open',
        [file.path],
        mode: ProcessStartMode.detached,
      );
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
                  FilledButton.tonalIcon(
                    onPressed: capture.canRecord ? onToggleRecording : null,
                    style: capture.isRecording
                        ? FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.errorContainer,
                            foregroundColor: theme.colorScheme.onErrorContainer,
                          )
                        : null,
                    icon: capture.isStoppingRecording
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            capture.isRecording
                                ? Icons.stop_circle_outlined
                                : Icons.fiber_manual_record_outlined,
                          ),
                    label: Text(
                      capture.isStoppingRecording
                          ? 'Salvando vídeo...'
                          : capture.isRecording
                          ? 'Parar Gravação (Ctrl+R)'
                          : 'Gravar Tela (Ctrl+R)',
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
              if (capture.isRecording) ...[
                const SizedBox(height: 16),
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.fiber_manual_record,
                          color: theme.colorScheme.error,
                          size: 16,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Gravando tela via scrcpy... Aperte Ctrl+R ou clique em Parar Gravação para fechar o vídeo com segurança.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
                      onPressed: devices.retryWatching,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Expanded(
                child: _PreviewPanel(
                  file: capture.lastCapture,
                  hasReadyDevice: devices.hasReadyDevice,
                  hasSelection: devices.selectedDevice?.isReady ?? false,
                  onOpenVideo: _openFile,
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
    required this.onOpenVideo,
  });

  final File? file;
  final bool hasReadyDevice;
  final bool hasSelection;
  final Future<void> Function(File file) onOpenVideo;

  bool get _isVideo {
    final path = file?.path.toLowerCase() ?? '';
    return path.endsWith('.mkv') || path.endsWith('.mp4');
  }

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
                  child: _isVideo
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.videocam_rounded,
                                  size: 56,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Gravação salva!',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 12),
                                FilledButton.tonalIcon(
                                  onPressed: () => onOpenVideo(file!),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Abrir vídeo'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Padding(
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
