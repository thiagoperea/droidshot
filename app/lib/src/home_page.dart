import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/capture_screen.dart';
import 'screens/history_screen.dart';
import 'screens/mirror_screen.dart';
import 'screens/settings_screen.dart';
import 'state/capture_controller.dart';
import 'state/devices_controller.dart';
import 'state/history_controller.dart';
import 'state/mirror_controller.dart';
import 'state/settings_controller.dart';
import 'ui/device_picker.dart';

enum _NavTab { capture, mirror, history, settings }

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.devices,
    required this.capture,
    required this.mirror,
    this.history,
    this.settings,
    this.autoWatch = true,
  });

  final DevicesController devices;
  final CaptureController capture;
  final MirrorController mirror;
  final HistoryController? history;
  final SettingsController? settings;
  final bool autoWatch;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  _NavTab _tab = _NavTab.capture;
  late final HistoryController _history;
  late final SettingsController _settings;
  late final bool _ownsHistory;

  @override
  void initState() {
    super.initState();
    _ownsHistory = widget.history == null;
    _history = widget.history ?? HistoryController(capture: widget.capture);
    _settings = widget.settings ??
        SettingsController(
          devices: widget.devices,
          capture: widget.capture,
          mirror: widget.mirror,
          history: _history,
        );
    widget.mirror.onPresetApplied = (preset) {
      _settings.saveDefaultPreset(preset);
    };
    widget.devices.refreshDevices();
    if (widget.autoWatch) {
      widget.devices.startWatching();
    }
  }

  @override
  void dispose() {
    if (_ownsHistory) {
      _history.dispose();
    }
    super.dispose();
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

  Future<void> _onToggleRecording() async {
    final file = await widget.capture.toggleRecording();
    if (!mounted || file == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gravação salva em ${file.path}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true):
            _onScreenshot,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true):
            _onToggleRecording,
        const SingleActivator(LogicalKeyboardKey.keyM, control: true):
            _onToggleMirror,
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
            actions: _tab == _NavTab.capture || _tab == _NavTab.mirror
                ? [
                    ListenableBuilder(
                      listenable: widget.devices,
                      builder: (context, _) {
                        final d = widget.devices;
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (d.isWatching)
                              Tooltip(
                                message:
                                    'Monitoramento automático (adb track-devices)',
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
                            const SizedBox(width: 16),
                          ],
                        );
                      },
                    ),
                  ]
                : null,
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
                    onToggleRecording: _onToggleRecording,
                  ),
                  _NavTab.mirror => MirrorScreen(
                    devices: widget.devices,
                    mirror: widget.mirror,
                  ),
                  _NavTab.history => HistoryScreen(history: _history),
                  _NavTab.settings => SettingsScreen(settings: _settings),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
