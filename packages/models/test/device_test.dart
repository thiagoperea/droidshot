import 'package:droidshot_models/droidshot_models.dart';
import 'package:test/test.dart';

void main() {
  group('Device', () {
    test('maps adb state strings correctly', () {
      expect(DeviceState.fromAdb('device'), DeviceState.ready);
      expect(DeviceState.fromAdb('offline'), DeviceState.offline);
      expect(DeviceState.fromAdb('unauthorized'), DeviceState.unauthorized);
      expect(DeviceState.fromAdb('recovery'), DeviceState.unknown);
    });

    test('formats displayName using model when available', () {
      const device = Device(
        serial: 'emulator-5554',
        state: DeviceState.ready,
        model: 'sdk_gphone64_x86_64',
      );
      expect(device.isReady, isTrue);
      expect(device.displayName, 'sdk gphone64 x86 64 (emulator-5554)');
    });

    test('falls back to serial when model is absent', () {
      const device = Device(serial: 'ABC123', state: DeviceState.unauthorized);
      expect(device.isReady, isFalse);
      expect(device.displayName, 'ABC123');
    });
  });
}
