# Droidshot

App desktop em Flutter/Dart para tirar screenshot, gravar tela e espelhar celulares Android usando `adb` e `scrcpy` — sem decorar flags no terminal.

Este repositório está sendo construído etapa por etapa como parte de uma série prática sobre **memória persistente para IA em texto puro (versionada no Git)**.

## Estado atual (`v1.0.0`)
- Memória persistente no Git: `AGENTS.md`, `docs/INDEX.md`, `docs/arch/` (estado atual), `docs/decisions/` (ADRs curtos) e `docs/SANITIZE.md`.
- 3 pacotes (`packages/models`, `packages/core`, `app`).
- Descoberta automática de aparelhos via `adb track-devices -l`, screenshot (`Ctrl+S`), gravação de tela em `.mkv` com parada segura (`Ctrl+R`), espelhamento com `scrcpy` (`Ctrl+M`) e presets, histórico com filtro de imagens/vídeos e tela de configurações.

## Rodar localmente

Requisitos: Flutter 3.47+, `adb` e `scrcpy` no `PATH` (ou configurados na aba Config.).

```bash
cd app
flutter pub get
flutter run -d windows
```

## Rodar testes

```bash
cd packages/models && dart test
cd ../core && dart test
cd ../../app && flutter test
```

## Licença

MIT © [Thiago Perea](https://github.com/thiagoperea)
