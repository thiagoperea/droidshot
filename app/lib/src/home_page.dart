import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/capture_screen.dart';
import 'screens/mirror_screen.dart';
import 'state/capture_controller.dart';
import 'state/devices_controller.dart';
import 'state/mirror_controller.dart';
import 'ui/device_picker.dart';

enum _NavTab { capture, mirror, history, settings }

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.devices,
    required this.capture,
    required this.mirror,
    this.autoWatch = true,
  });

  final DevicesController devices;
  final CaptureController capture;
  final MirrorController mirror;
  final bool autoWatch;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  _NavTab _tab = _NavTab.capture;

  @override
  void initState() {
    super.initState();
    widget.devices.refreshDevices();
    if (widget.autoWatch) {
      widget.devices.startWatching();
    }
  }

  Future<void> _onScreenshot() async {
    final file = await widget.capture.takeScreenshot();
    if (!mounted || file == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Screenshot salvo em ${file.path}')),
    );
  }

  Future<void> _onToggleMirror() async {
    await widget.mirror.toggleMirror();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true):
            _onScreenshot,
        const SingleActivator(LogicalKeyboardKey.keyM, control: true):
            _onToggleMirror,
        const SingleActivator(LogicalKeyboardKey.f5):
            widget.devices.refreshDevices,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.smartphone_rounded),
                SizedBox(width: 8),
                Text('Droidshot'),
              ],
            ),
            actions: [
              ListenableBuilder(
                listenable: widget.devices,
                builder: (context, _) {
                  final d = widget.devices;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (d.isWatching)
                        Tooltip(
                          message: 'Monitoramento automático (adb track-devices)',
                          child: Icon(
                            Icons.sensors_rounded,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      const SizedBox(width: 8),
                      DevicePicker(
                        devices: d.devices,
                        selected: d.selectedDevice,
                        onChanged: d.selectDevice,
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Atualizar aparelhos (F5)',
                        onPressed: d.isLoading ? null : d.refreshDevices,
                        icon: d.isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded),
                      ),
                      const SizedBox(width: 12),
                    ],
                  );
                },
              ),
            ],
          ),
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: _tab.index,
                onDestinationSelected: (index) {
                  setState(() => _tab = _NavTab.values[index]);
                },
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.camera_alt_outlined),
                    selectedIcon: Icon(Icons.camera_alt),
                    label: Text('Capturar'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.cast_outlined),
                    selectedIcon: Icon(Icons.cast_connected),
                    label: Text('Espelhar'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.photo_library_outlined),
                    selectedIcon: Icon(Icons.photo_library),
                    label: Text('Histórico'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: Text('Config.'),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: switch (_tab) {
                  _NavTab.capture => CaptureScreen(
                    devices: widget.devices,
                    capture: widget.capture,
                    onScreenshot: _onScreenshot,
                  ),
                  _NavTab.mirror => MirrorScreen(
                    devices: widget.devices,
                    mirror: widget.mirror,
                  ),
                  _NavTab.history => const _PlaceholderScreen(
                    icon: Icons.photo_library_outlined,
                    title: 'Histórico de capturas',
                    subtitle: 'Será implementado na Etapa 4.',
                  ),
                  _NavTab.settings => const _PlaceholderScreen(
                    icon: Icons.settings_outlined,
                    title: 'Configurações',
                    subtitle:
                        'Pasta de capturas, tema e caminhos de adb/scrcpy chegam na Etapa 4.',
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
