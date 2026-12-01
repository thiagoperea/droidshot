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
