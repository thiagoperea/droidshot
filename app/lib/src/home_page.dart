import 'dart:io';

import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'capture_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.controller});

  final CaptureController controller;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    widget.controller.refreshDevices();
  }

  Future<void> _onScreenshot() async {
    final file = await widget.controller.takeScreenshot();
    if (!mounted || file == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Screenshot salvo em ${file.path}')),
    );
  }

  Future<void> _openCapturesFolder() async {
    final dir = widget.controller.capturesDirectory;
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
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true):
            _onScreenshot,
        const SingleActivator(LogicalKeyboardKey.f5):
            widget.controller.refreshDevices,
      },
      child: Focus(
        autofocus: true,
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final c = widget.controller;
            final theme = Theme.of(context);

            return Scaffold(
              appBar: AppBar(
                title: const Row(
                  children: [
                    Icon(Icons.smartphone_rounded),
                    SizedBox(width: 8),
                    Text('Droidshot'),
                  ],
                ),
                actions: [
                  _DevicePicker(
                    devices: c.devices,
                    selected: c.selectedDevice,
                    onChanged: c.selectDevice,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Atualizar aparelhos (F5)',
                    onPressed: c.isLoadingDevices ? null : c.refreshDevices,
                    icon: c.isLoadingDevices
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        FilledButton.icon(
                          onPressed: c.canCapture ? _onScreenshot : null,
                          icon: c.isCapturing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.camera_alt_outlined),
                          label: Text(
                            c.isCapturing
                                ? 'Capturando...'
                                : 'Tirar Screenshot (Ctrl+S)',
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: _openCapturesFolder,
                          icon: const Icon(Icons.folder_open_outlined),
                          label: const Text('Abrir pasta'),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            c.capturesDirectory.path,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (c.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      MaterialBanner(
                        content: Text(c.errorMessage!),
                        leading: Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.error,
                        ),
                        actions: [
                          TextButton(
                            onPressed: c.refreshDevices,
                            child: const Text('Tentar novamente'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    Expanded(
                      child: _PreviewPanel(
                        file: c.lastScreenshot,
                        hasReadyDevice: c.devices.any((d) => d.isReady),
                        hasSelection: c.selectedDevice?.isReady ?? false,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DevicePicker extends StatelessWidget {
  const _DevicePicker({
    required this.devices,
    required this.selected,
    required this.onChanged,
  });

  final List<Device> devices;
  final Device? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (devices.isEmpty) {
      return const Chip(
        avatar: Icon(Icons.usb_off, size: 16),
        label: Text('Nenhum aparelho'),
      );
    }

    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: selected?.serial,
        hint: const Text('Escolha um aparelho'),
        items: devices.map((device) {
          final status = switch (device.state) {
            DeviceState.ready => '',
            DeviceState.unauthorized => ' [não autorizado]',
            DeviceState.offline => ' [offline]',
            DeviceState.unknown => ' [indisponível]',
          };
          return DropdownMenuItem<String>(
            value: device.serial,
            enabled: device.isReady,
            child: Text('${device.displayName}$status'),
          );
        }).toList(),
        onChanged: onChanged,
      ),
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
