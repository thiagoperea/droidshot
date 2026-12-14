---
summary: "Por que gravações do scrcpy no Windows usam CTRL_C_EVENT em vez de Process.kill"
tags: [decision, windows, scrcpy]
---
# 004: Parada graciosa de gravação no Windows
- **Contexto:** `scrcpy --no-window --record=...` só grava o cabeçalho final do `.mkv`/`.mp4` ao receber interrupção limpa (`SIGINT` / `Ctrl+C`).
- **Decisão:** No Windows, `ProcessHandle.interrupt()` envia `CTRL_C_EVENT` ao console do processo via `AttachConsole` + `GenerateConsoleCtrlEvent` (FFI direto em modo GUI ou helper PowerShell quando já existe console). Só chama `kill()` após timeout de 5s.
- **Trade-off:** Evita arquivos `.mkv` corrompidos sem depender de `ffmpeg` para reparo pós-gravação, em troca de ~100 linhas específicas de Win32 FFI em `windows_process.dart`.
