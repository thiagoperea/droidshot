import 'package:flutter/material.dart';

import 'src/home_page.dart';
import 'src/state/capture_controller.dart';
import 'src/state/devices_controller.dart';
import 'src/state/mirror_controller.dart';

void main() {
  final devices = DevicesController();
  final capture = CaptureController(devices: devices);
  final mirror = MirrorController(devices: devices);
  runApp(DroidshotApp(devices: devices, capture: capture, mirror: mirror));
}

class DroidshotApp extends StatelessWidget {
  const DroidshotApp({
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
        autoWatch: autoWatch,
      ),
    );
  }
}
