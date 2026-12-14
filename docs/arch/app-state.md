---
summary: "Controllers do app Flutter, regra de seleção de aparelho, navegação e atalhos"
tags: [arch, state, ui]
---

# App: Estado, Navegação e Atalhos

## Controllers (`app/lib/src/state/`)
- `DevicesController`: inicia `DeviceWatcher` (`adb track-devices -l`) automaticamente e expõe `retryWatching()` caso o `adb` falhe. Aplica `resolveSelectedSerial` a cada atualização:
  1. **Lembrado pronto**: mantém o último serial escolhido se continuar `ready`.
  2. **Único pronto**: se houver exatamente 1 aparelho `ready`, seleciona sozinho.
  3. **Pedir escolha**: se houver 0 ou 2+ prontos sem lembrado válido, deixa `selectedDevice = null`.
- `CaptureController`: escuta `DevicesController`, dispara `AdbClient.screencap` (`.png`) e gerencia `RecordingRunner` (`.mkv`) via `toggleRecording()` na pasta configurada (padrão `~/Pictures/Droidshot/`).
- `MirrorController`: escuta `DevicesController`, mantém `MirrorSettings`, aplica presets, gera `commandPreview` e gerencia uma `MirrorSession` ativa por vez.
- `HistoryController`: escuta `CaptureController`, lista PNGs via `CaptureFiles.listCaptures` e remove capturas do disco.
- `SettingsController`: carrega e persiste `AppSettings` via `SettingsStore`, salva o preset escolhido na aba Espelhar, propaga pasta/caminhos para os outros controllers e testa `adb`/`scrcpy` com `ToolChecker`.

## UI e Navegação (`app/lib/src/`)
- `HomePage` usa `NavigationRail` com 4 abas funcionais: **Capturar**, **Espelhar**, **Histórico** (`HistoryScreen`) e **Config.** (`SettingsScreen`).
- `DevicePicker` na `AppBar` aparece nas abas **Capturar** e **Espelhar**.
- `CommandPreview` exibe o comando `scrcpy` em fonte monoespaçada com botão de copiar.
- Atalhos globais: `Ctrl+S` (screenshot), `Ctrl+R` (iniciar/parar gravação de tela), `Ctrl+M` (iniciar/parar espelhamento).
