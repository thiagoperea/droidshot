---
summary: "Contratos de ProcessRunner, adb (devices, track-devices, screencap) e scrcpy (MirrorRunner e RecordingRunner)"
tags: [arch, adb, scrcpy]
---

# Core: Integração com `adb` e `scrcpy`

## Abstração de processos (`process_runner.dart`)
- `ProcessRunner` expõe `run(exe, args)` (comandos curtos) e `start(exe, args) -> ProcessHandle` (processos contínuos, com `interrupt()` e `kill()`).
- `SystemProcessRunner` é a implementação padrão. Testes injetam fakes sem subir binários reais.

## `adb` (`adb_client.dart` e `device_watcher.dart`)
- `AdbClient.listDevices()`: roda `adb devices -l` e parseia com `parseAdbDevices`.
- `AdbClient.screencap(serial)`: roda `adb -s <serial> exec-out screencap -p` e valida o cabeçalho PNG de 8 bytes.
- `DeviceWatcher.watch()`: mantém `adb track-devices -l` aberto, decodifica quadros com prefixo hexadecimal de 4 bytes via `TrackFrameDecoder` (normalizando `\r\n` -> `\n` do stdout no Windows), descarta listas idênticas em sequência e reconecta com atraso se o processo cair. Cancelar a assinatura mata o `adb`.

## `scrcpy` (`mirror_settings.dart` e `mirror_runner.dart`)
- `MirrorSettings` (em `packages/models`) guarda resolução (`maxSize`), bitrate (`bitRateMbps`), `maxFps` e flags booleanas (`showTouches`, `stayAwake`, `turnScreenOff`, `alwaysOnTop`, `noAudio`).
- Presets embutidos: `Padrão`, `Demo`, `Baixa latência` e `Qualidade`.
- `toArgs(serial)` gera a lista exata passada ao processo; `commandLine(serial)` gera a string copiável a partir da mesma lista (garantindo que o preview na UI é idêntico ao executado).
- `MirrorRunner.start(serial, settings)` sobe `scrcpy` e devolve `MirrorSession` (com `exitCode`, `recentLogs` e `stop()`).
- `RecordingRunner.start(serial, outputFile)` sobe `scrcpy --no-window --record=...` e devolve `RecordingSession`; `stop()` chama `interrupt()` (`CTRL_C_EVENT` no Windows via `windows_process.dart`, `SIGINT` no POSIX) antes de recorrer a `kill()`.

## Arquivos, configurações e diagnóstico
- `CaptureFiles`: resolve pasta padrão (`~/Pictures/Droidshot`), salva PNGs, prepara arquivos `.mkv`, lista `CaptureEntry` (`.png`, `.mkv`, `.mp4`) ordenados por data decrescente (`listCaptures`) e exclui arquivos (`deleteCapture`).
- `SettingsStore`: lê e grava `AppSettings` em JSON (`%APPDATA%/droidshot/settings.json` no Windows ou `~/.config/droidshot/settings.json`).
- `ToolChecker`: valida `adb version` e `scrcpy --version` via `ProcessRunner`.
