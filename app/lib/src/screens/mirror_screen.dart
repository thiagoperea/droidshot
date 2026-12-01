import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/material.dart';

import '../state/devices_controller.dart';
import '../state/mirror_controller.dart';
import '../ui/command_preview.dart';

class MirrorScreen extends StatelessWidget {
  const MirrorScreen({
    super.key,
    required this.devices,
    required this.mirror,
  });

  final DevicesController devices;
  final MirrorController mirror;

  static const _sizeOptions = <(int, String)>[
    (0, 'Original'),
    (1024, '1024 px'),
    (1280, '1280 px'),
    (1920, '1920 px'),
  ];

  static const _bitrateOptions = <(int, String)>[
    (0, 'Padrão (8 Mbps)'),
    (4, '4 Mbps'),
    (8, '8 Mbps'),
    (16, '16 Mbps'),
  ];

  static const _fpsOptions = <(int, String)>[
    (0, 'Sem limite'),
    (30, '30 FPS'),
    (60, '60 FPS'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listenable = Listenable.merge([devices, mirror]);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final s = mirror.settings;
        final isRunning = mirror.isRunning;
        final activePreset = mirror.activePresetName;
        final controlsEnabled = !isRunning;

        return SingleChildScrollView(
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
                    onPressed: isRunning
                        ? mirror.stopMirror
                        : (mirror.canStart ? mirror.startMirror : null),
                    style: isRunning
                        ? FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.error,
                            foregroundColor: theme.colorScheme.onError,
                          )
                        : null,
                    icon: mirror.isStarting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            isRunning
                                ? Icons.stop_circle_outlined
                                : Icons.cast_connected_rounded,
                          ),
                    label: Text(
                      mirror.isStarting
                          ? 'Iniciando...'
                          : isRunning
                          ? 'Parar espelhamento (Ctrl+M)'
                          : 'Espelhar tela (Ctrl+M)',
                    ),
                  ),
                  if (isRunning)
                    Chip(
                      avatar: Icon(
                        Icons.fiber_manual_record,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      label: Text('Espelhando ${mirror.activeSerial}'),
                    )
                  else if (devices.selectedDevice == null)
                    Text(
                      devices.hasReadyDevice
                          ? 'Selecione um aparelho na barra superior.'
                          : 'Conecte um aparelho Android para espelhar.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (mirror.errorMessage != null) ...[
                const SizedBox(height: 16),
                MaterialBanner(
                  content: Text(mirror.errorMessage!),
                  leading: Icon(
                    Icons.error_outline,
                    color: theme.colorScheme.error,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => mirror.updateSettings(s),
                      child: const Text('Fechar'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Text('Presets', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MirrorSettings.presets.keys.map((name) {
                  return ChoiceChip(
                    label: Text(name),
                    selected: activePreset == name,
                    onSelected: controlsEnabled
                        ? (_) => mirror.applyPreset(name)
                        : null,
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Vídeo', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          _OptionDropdown<int>(
                            label: 'Resolução máxima',
                            value: s.maxSize,
                            options: _sizeOptions,
                            enabled: controlsEnabled,
                            onChanged: (v) =>
                                mirror.updateSettings(s.copyWith(maxSize: v)),
                          ),
                          _OptionDropdown<int>(
                            label: 'Bitrate',
                            value: s.bitRateMbps,
                            options: _bitrateOptions,
                            enabled: controlsEnabled,
                            onChanged: (v) => mirror.updateSettings(
                              s.copyWith(bitRateMbps: v),
                            ),
                          ),
                          _OptionDropdown<int>(
                            label: 'FPS máximo',
                            value: s.maxFps,
                            options: _fpsOptions,
                            enabled: controlsEnabled,
                            onChanged: (v) =>
                                mirror.updateSettings(s.copyWith(maxFps: v)),
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                      Text('Comportamento', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Mostrar toques na tela'),
                        subtitle: const Text('--show-touches'),
                        value: s.showTouches,
                        onChanged: controlsEnabled
                            ? (v) => mirror.updateSettings(
                                s.copyWith(showTouches: v),
                              )
                            : null,
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Manter tela ligada'),
                        subtitle: const Text('--stay-awake'),
                        value: s.stayAwake,
                        onChanged: controlsEnabled
                            ? (v) => mirror.updateSettings(
                                s.copyWith(stayAwake: v),
                              )
                            : null,
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Apagar tela física do aparelho'),
                        subtitle: const Text('--turn-screen-off'),
                        value: s.turnScreenOff,
                        onChanged: controlsEnabled
                            ? (v) => mirror.updateSettings(
                                s.copyWith(turnScreenOff: v),
                              )
                            : null,
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Janela sempre no topo'),
                        subtitle: const Text('--always-on-top'),
                        value: s.alwaysOnTop,
                        onChanged: controlsEnabled
                            ? (v) => mirror.updateSettings(
                                s.copyWith(alwaysOnTop: v),
                              )
                            : null,
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Desativar áudio'),
                        subtitle: const Text('--no-audio'),
                        value: s.noAudio,
                        onChanged: controlsEnabled
                            ? (v) =>
                                mirror.updateSettings(s.copyWith(noAudio: v))
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CommandPreview(
                title: 'Comando scrcpy',
                command: mirror.commandPreview,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OptionDropdown<T> extends StatelessWidget {
  const _OptionDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> options;
  final bool enabled;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isDense: true,
            isExpanded: true,
            items: options
                .map(
                  (opt) => DropdownMenuItem<T>(
                    value: opt.$1,
                    child: Text(opt.$2),
                  ),
                )
                .toList(),
            onChanged: enabled
                ? (next) {
                    if (next != null) onChanged(next);
                  }
                : null,
          ),
        ),
      ),
    );
  }
}
