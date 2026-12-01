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

  group('resolveSelectedSerial', () {
    const devA = Device(serial: 'A', state: DeviceState.ready);
    const devB = Device(serial: 'B', state: DeviceState.ready);
    const devOffline = Device(serial: 'A', state: DeviceState.offline);

    test('keeps remembered device when it is ready', () {
      expect(
        resolveSelectedSerial(devices: [devA, devB], rememberedSerial: 'B'),
        'B',
      );
    });

    test('picks sole ready device when remembered is absent or offline', () {
      expect(
        resolveSelectedSerial(
          devices: [devOffline, devB],
          rememberedSerial: 'A',
        ),
        'B',
      );
    });

    test('returns null when multiple devices are ready and none remembered', () {
      expect(
        resolveSelectedSerial(devices: [devA, devB], rememberedSerial: null),
        isNull,
      );
    });

    test('returns null when no device is ready', () {
      expect(
        resolveSelectedSerial(devices: [devOffline], rememberedSerial: 'A'),
        isNull,
      );
    });
  });
}
