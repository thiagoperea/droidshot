import 'package:flutter/material.dart';

import 'src/home_page.dart';
import 'src/state/capture_controller.dart';
import 'src/state/devices_controller.dart';
import 'src/state/history_controller.dart';
import 'src/state/mirror_controller.dart';
import 'src/state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final devices = DevicesController();
  final capture = CaptureController(devices: devices);
  final mirror = MirrorController(devices: devices);
  final history = HistoryController(capture: capture);
  final settings = SettingsController(
    devices: devices,
    capture: capture,
    mirror: mirror,
    history: history,
  );
  await settings.load();
  runApp(
    DroidshotApp(
      devices: devices,
      capture: capture,
      mirror: mirror,
      history: history,
      settings: settings,
    ),
  );
}

class DroidshotApp extends StatelessWidget {
  const DroidshotApp({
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Droidshot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00897B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00897B),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: HomePage(
        devices: devices,
        capture: capture,
        mirror: mirror,
        history: history,
        settings: settings,
        autoWatch: autoWatch,
      ),
    );
  }
}
