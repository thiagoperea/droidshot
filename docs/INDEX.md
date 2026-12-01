# Índice de Documentação

> Leia este arquivo primeiro. Filtre por tag ou resumo e abra só o que precisar.

| Arquivo | Resumo | Tags |
|---|---|---|
| `docs/arch/overview.md` | Visão geral dos 3 pacotes do Droidshot e fluxo atual de descoberta, screenshot e espelhamento | `arch`, `adb`, `scrcpy`, `ui` |
| `docs/arch/core-adb-scrcpy.md` | Contratos de ProcessRunner, adb (devices, track-devices, screencap) e scrcpy (MirrorSettings e MirrorRunner) | `arch`, `adb`, `scrcpy` |
| `docs/arch/app-state.md` | Controllers do app Flutter, regra de seleção de aparelho, navegação e atalhos | `arch`, `state`, `ui` |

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
