---
summary: "Configurações persistidas em JSON puro no SettingsStore em vez de shared_preferences"
tags: [decision, arch, state]
---
# 001: Configurações em arquivo JSON puro
- **Contexto:** Precisávamos salvar pasta de saída, caminhos de `adb`/`scrcpy` e preset padrão entre sessões.
- **Decisão:** Usar `SettingsStore` em `packages/core` gravando JSON em `%APPDATA%/droidshot/settings.json` (ou `~/.config/droidshot/settings.json`), sem depender do plugin `shared_preferences`.
- **Trade-off:** Mantém `core` 100% Dart puro e testável com `dart test`, abrindo mão de abstração nativa de plataforma que não é necessária no desktop.
