enum DeviceState {
  ready,
  offline,
  unauthorized,
  unknown;

  static DeviceState fromAdb(String raw) {
    return switch (raw.trim().toLowerCase()) {
      'device' => DeviceState.ready,
      'offline' => DeviceState.offline,
      'unauthorized' => DeviceState.unauthorized,
      _ => DeviceState.unknown,
    };
  }
}

class Device {
  const Device({
    required this.serial,
    required this.state,
    this.model,
    this.product,
  });

  final String serial;
  final DeviceState state;
  final String? model;
  final String? product;

  bool get isReady => state == DeviceState.ready;

  String get displayName {
    final cleanModel = model?.replaceAll('_', ' ').trim();
    if (cleanModel != null && cleanModel.isNotEmpty) {
      return '$cleanModel ($serial)';
    }
    return serial;
  }

  @override
  bool operator ==(Object other) =>
      other is Device &&
      other.serial == serial &&
      other.state == state &&
      other.model == model &&
      other.product == product;

  @override
  int get hashCode => Object.hash(serial, state, model, product);

  @override
  String toString() => 'Device($serial, $state, model: $model)';
}

/// Regra de seleção previsível de aparelho:
/// 1. Se [rememberedSerial] estiver na lista e pronto, mantém.
/// 2. Senão, se houver exatamente 1 aparelho pronto, seleciona automaticamente.
/// 3. Senão, retorna `null` para pedir escolha ao usuário.
String? resolveSelectedSerial({
  required List<Device> devices,
  String? rememberedSerial,
}) {
  if (rememberedSerial != null) {
    for (final device in devices) {
      if (device.serial == rememberedSerial && device.isReady) {
        return device.serial;
      }
    }
  }
  final ready = devices.where((d) => d.isReady).toList();
  return ready.length == 1 ? ready.first.serial : null;
}
