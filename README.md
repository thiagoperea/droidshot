# Droidshot

App desktop em Flutter/Dart para tirar screenshot, gravar tela e espelhar celulares Android usando `adb` e `scrcpy` — sem decorar flags no terminal.

Este repositório está sendo construído etapa por etapa como parte de uma série prática sobre **memória persistente para IA em texto puro (versionada no Git)**.

## Estado atual (`etapa-1-scaffold`)
- Estrutura de memória persistente (`AGENTS.md`, `docs/INDEX.md`, `docs/arch/`, `docs/decisions/`, `tasks/`, `docs/SANITIZE.md`).
- Monorepo em 3 pacotes (`packages/models`, `packages/core`, `app`).
- Listagem de aparelhos via `adb devices -l` e captura de screenshot (`Ctrl+S`) com preview na tela.

## Rodar localmente

Requisitos: Flutter 3.47+ e `adb` no `PATH`.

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
