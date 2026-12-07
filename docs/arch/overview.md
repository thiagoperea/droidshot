---
summary: "Visão geral dos 3 pacotes do Droidshot e fluxo atual de descoberta, screenshot e espelhamento"
tags: [arch, adb, scrcpy, ui]
---

# Visão Geral da Arquitetura

O Droidshot roda como processo único em Flutter/Dart com três pacotes:

- `packages/models`: modelos imutáveis e regras puras sem dependências externas (`Device`, `DeviceState`, `resolveSelectedSerial`, `MirrorSettings`, `AppSettings`, `CaptureEntry`).
- `packages/core`: Dart puro (sem Flutter). Orquestra `adb`, `scrcpy`, arquivos de captura (`CaptureFiles`), persistência (`SettingsStore`) e checagem de binários (`ToolChecker`) sobre `ProcessRunner`.
- `app/`: UI desktop em Flutter Material 3 com `NavigationRail` (Capturar, Espelhar, Histórico, Configurações) e 5 controllers (`DevicesController`, `CaptureController`, `MirrorController`, `HistoryController`, `SettingsController`).

## Limites entre camadas
- `models` não importa `core` nem Flutter.
- `core` importa apenas `models` e SDK Dart (`dart:io`, `dart:async`, `dart:convert`).
- `app` consome `models` e `core`; nunca monta comandos de `adb`/`scrcpy` diretamente na UI.
