import 'package:droidshot_models/droidshot_models.dart';
import 'package:test/test.dart';

void main() {
  group('MirrorSettings', () {
    test('builds minimal args for default settings', () {
      const settings = MirrorSettings();
      expect(settings.toArgs('ABC123'), ['-s', 'ABC123']);
      expect(settings.commandLine('ABC123'), 'scrcpy -s ABC123');
    });

    test('translates all enabled options into scrcpy flags', () {
      const settings = MirrorSettings(
        maxSize: 1280,
        bitRateMbps: 8,
        maxFps: 60,
        showTouches: true,
        stayAwake: true,
        turnScreenOff: true,
        alwaysOnTop: true,
        noAudio: true,
      );

      expect(settings.toArgs('R58M123'), [
        '-s',
        'R58M123',
        '--max-size=1280',
        '--video-bit-rate=8M',
        '--max-fps=60',
        '--show-touches',
        '--stay-awake',
        '--turn-screen-off',
        '--always-on-top',
        '--no-audio',
      ]);
    });

    test('quotes executable path with spaces in commandLine', () {
      final preset = MirrorSettings.presets['Demo']!;
      final cmd = preset.commandLine(
        'emulator-5554',
        scrcpy: r'C:\Program Files\scrcpy\scrcpy.exe',
      );
      expect(
        cmd,
        r'"C:\Program Files\scrcpy\scrcpy.exe" -s emulator-5554 --max-size=1280 --show-touches --stay-awake',
      );
    });

    test('exposes expected presets', () {
      expect(
        MirrorSettings.presets.keys,
        containsAll(['Padrão', 'Demo', 'Baixa latência', 'Qualidade']),
      );
    });
  });
}
