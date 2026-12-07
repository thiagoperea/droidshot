---
summary: "Chamadas a adb e scrcpy passam por ProcessRunner para testar sem binários reais"
tags: [decision, arch, adb, scrcpy]
---
# 003: Abstração ProcessRunner para adb e scrcpy
- **Contexto:** Testar listagem de aparelhos, `track-devices`, `screencap`, `scrcpy` e checagem de versão em CI sem celular conectado.
- **Decisão:** `AdbClient`, `DeviceWatcher`, `MirrorRunner` e `ToolChecker` recebem `ProcessRunner` por injeção (padrão `SystemProcessRunner`).
- **Trade-off:** Pequena camada extra em `packages/core`, em troca de testes determinísticos em milissegundos usando fakes.
