import 'package:droidshot_models/droidshot_models.dart';
import 'package:flutter/material.dart';

class DevicePicker extends StatelessWidget {
  const DevicePicker({
    super.key,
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
