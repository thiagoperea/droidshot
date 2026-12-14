# Índice de Documentação

> Leia este arquivo primeiro. Filtre por tag ou resumo e abra só o que precisar.

| Arquivo | Resumo | Tags |
|---|---|---|
| `docs/arch/overview.md` | Visão geral dos 3 pacotes do Droidshot e fluxo atual de descoberta, screenshot, espelhamento, histórico e configurações | `arch`, `adb`, `scrcpy`, `ui` |
| `docs/arch/core-adb-scrcpy.md` | Contratos de ProcessRunner, adb, scrcpy, CaptureFiles, SettingsStore e ToolChecker | `arch`, `adb`, `scrcpy` |
| `docs/arch/app-state.md` | Controllers do app Flutter, regra de seleção de aparelho, histórico, configurações e atalhos | `arch`, `state`, `ui` |
| `docs/decisions/001-json-file-settings.md` | Por que salvar configurações em JSON puro via SettingsStore em vez de shared_preferences | `decision`, `arch`, `state` |
| `docs/decisions/002-history-from-filesystem.md` | Por que o Histórico lê PNGs direto da pasta de saída em vez de manter banco ou índice | `decision`, `arch`, `ui` |
| `docs/decisions/003-process-runner-abstraction.md` | Por que adb e scrcpy passam pela interface ProcessRunner | `decision`, `arch`, `adb`, `scrcpy` |
| `docs/decisions/004-windows-ctrl-c-recording.md` | Por que gravações do scrcpy no Windows usam CTRL_C_EVENT em vez de Process.kill | `decision`, `windows`, `scrcpy` |

## Tags permitidas

Mantenha esta lista curta. Só crie tag nova se realmente não couber em nenhuma abaixo:

- `arch` — estrutura, módulos e contratos atuais
- `decision` — escolha técnica e trade-offs (ADR)
- `setup` — ambiente, build e testes
- `adb` — integração com Android Debug Bridge
- `scrcpy` — espelhamento e gravação via scrcpy
- `state` — controllers e fluxo de estado no app
- `ui` — telas, widgets e atalhos no app Flutter
- `windows` — particularidades de processo/janela no Windows
