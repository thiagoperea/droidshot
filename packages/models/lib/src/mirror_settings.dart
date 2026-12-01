/// Opções de espelhamento traduzidas 1:1 para flags do `scrcpy`.
class MirrorSettings {
  const MirrorSettings({
    this.maxSize = 0,
    this.bitRateMbps = 0,
    this.maxFps = 0,
    this.showTouches = false,
    this.stayAwake = false,
    this.turnScreenOff = false,
    this.alwaysOnTop = false,
    this.noAudio = false,
  });

  /// Maior lado do vídeo em pixels (0 = resolução original).
  final int maxSize;

  /// Taxa de bits de vídeo em Mbps (0 = padrão do scrcpy).
  final int bitRateMbps;

  /// Limite de FPS (0 = sem limite).
  final int maxFps;

  final bool showTouches;
  final bool stayAwake;
  final bool turnScreenOff;
  final bool alwaysOnTop;
  final bool noAudio;

  static const presets = <String, MirrorSettings>{
    'Padrão': MirrorSettings(),
    'Demo': MirrorSettings(
      maxSize: 1280,
      showTouches: true,
      stayAwake: true,
    ),
    'Baixa latência': MirrorSettings(
      maxSize: 1024,
      bitRateMbps: 4,
      maxFps: 30,
    ),
    'Qualidade': MirrorSettings(
      bitRateMbps: 16,
      maxFps: 60,
    ),
  };

  /// Retorna os argumentos exatos passados ao binário `scrcpy`.
  List<String> toArgs(String serial) {
    final args = <String>['-s', serial];
    if (maxSize > 0) args.add('--max-size=$maxSize');
    if (bitRateMbps > 0) args.add('--video-bit-rate=${bitRateMbps}M');
    if (maxFps > 0) args.add('--max-fps=$maxFps');
    if (showTouches) args.add('--show-touches');
    if (stayAwake) args.add('--stay-awake');
    if (turnScreenOff) args.add('--turn-screen-off');
    if (alwaysOnTop) args.add('--always-on-top');
    if (noAudio) args.add('--no-audio');
    return args;
  }

  /// Linha de comando copiável equivalente à lista de [toArgs].
  String commandLine(String serial, {String scrcpy = 'scrcpy'}) {
    return [scrcpy, ...toArgs(serial)].map(_quoteArg).join(' ');
  }

  MirrorSettings copyWith({
    int? maxSize,
    int? bitRateMbps,
    int? maxFps,
    bool? showTouches,
    bool? stayAwake,
    bool? turnScreenOff,
    bool? alwaysOnTop,
    bool? noAudio,
  }) {
    return MirrorSettings(
      maxSize: maxSize ?? this.maxSize,
      bitRateMbps: bitRateMbps ?? this.bitRateMbps,
      maxFps: maxFps ?? this.maxFps,
      showTouches: showTouches ?? this.showTouches,
      stayAwake: stayAwake ?? this.stayAwake,
      turnScreenOff: turnScreenOff ?? this.turnScreenOff,
      alwaysOnTop: alwaysOnTop ?? this.alwaysOnTop,
      noAudio: noAudio ?? this.noAudio,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MirrorSettings &&
      other.maxSize == maxSize &&
      other.bitRateMbps == bitRateMbps &&
      other.maxFps == maxFps &&
      other.showTouches == showTouches &&
      other.stayAwake == stayAwake &&
      other.turnScreenOff == turnScreenOff &&
      other.alwaysOnTop == alwaysOnTop &&
      other.noAudio == noAudio;

  @override
  int get hashCode => Object.hash(
    maxSize,
    bitRateMbps,
    maxFps,
    showTouches,
    stayAwake,
    turnScreenOff,
    alwaysOnTop,
    noAudio,
  );
}

String _quoteArg(String arg) {
  if (arg.isNotEmpty && !RegExp(r'[\s"&|<>^()]').hasMatch(arg)) {
    return arg;
  }
  return '"${arg.replaceAll('"', r'\"')}"';
}
