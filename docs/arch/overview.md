---
summary: "Visão geral dos 3 pacotes do Droidshot e fluxo atual de listagem e screenshot via adb"
tags: [arch, adb, ui]
---

# Visão Geral da Arquitetura

O Droidshot roda como processo único em Flutter/Dart com três pacotes:

- `packages/models`: modelos imutáveis sem dependências externas (`Device`, `DeviceState`).
- `packages/core`: Dart puro (sem Flutter). Fala com o `adb` (`AdbClient`, `ProcessRunner`) e grava capturas (`CaptureFiles`). Testável com `dart test` usando `ProcessRunner` fake.
- `app/`: UI desktop em Flutter Material 3 (`HomePage` + `CaptureController`). Consome `models` e `core`.

## Fluxo atual (Etapa 1)
1. Ao abrir, `CaptureController.refreshDevices()` executa `adb devices -l` e parseia os aparelhos.
2. Se houver exatamente 1 aparelho pronto (`ready`), seleciona automaticamente.
3. `takeScreenshot()` chama `adb -s <serial> exec-out screencap -p`, valida o cabeçalho PNG e salva em `~/Pictures/Droidshot/YYYY-MM-DD_HH-mm-ss_<modelo>.png`.
