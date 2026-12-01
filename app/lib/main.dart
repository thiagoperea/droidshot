import 'package:flutter/material.dart';

import 'src/capture_controller.dart';
import 'src/home_page.dart';

void main() {
  runApp(DroidshotApp(controller: CaptureController()));
}

class DroidshotApp extends StatelessWidget {
  const DroidshotApp({super.key, required this.controller});

  final CaptureController controller;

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
      home: HomePage(controller: controller),
    );
  }
}
