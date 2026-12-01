---
summary: "Controllers do app Flutter, regra de seleção de aparelho, navegação e atalhos"
tags: [arch, state, ui]
---

# App: Estado, Navegação e Atalhos

## Controllers (`app/lib/src/state/`)
- `DevicesController`: inicia `DeviceWatcher` (`adb track-devices -l`) e aceita atualização manual (`F5`). Aplica `resolveSelectedSerial` a cada atualização:
  1. **Lembrado pronto**: mantém o último serial escolhido se continuar `ready`.
  2. **Único pronto**: se houver exatamente 1 aparelho `ready`, seleciona sozinho.
  3. **Pedir escolha**: se houver 0 ou 2+ prontos sem lembrado válido, deixa `selectedDevice = null`.
- `CaptureController`: escuta `DevicesController`, dispara `AdbClient.screencap` e salva em `~/Pictures/Droidshot/YYYY-MM-DD_HH-mm-ss_<modelo>.png`.
- `MirrorController`: escuta `DevicesController`, mantém `MirrorSettings`, aplica presets, gera `commandPreview` e gerencia uma `MirrorSession` ativa por vez.

## UI e Navegação (`app/lib/src/`)
- `HomePage` usa `NavigationRail` com 4 abas: **Capturar**, **Espelhar**, **Histórico** (placeholder) e **Config.** (placeholder).
- `DevicePicker` na `AppBar` compartilha o aparelho selecionado entre todas as abas.
- `CommandPreview` exibe o comando `scrcpy` em fonte monoespaçada com botão de copiar.
- Atalhos globais: `Ctrl+S` (screenshot), `Ctrl+M` (iniciar/parar espelhamento), `F5` (atualizar aparelhos).
