# AGENTS.md — Droidshot

## Sobre o projeto
- **Droidshot**: app desktop em Flutter/Dart para tirar screenshot, gravar tela e espelhar celulares Android usando `adb` e `scrcpy`.
- Estrutura: `packages/models` (modelos puros), `packages/core` (orquestração de `adb`/arquivos em Dart puro) e `app/` (UI Flutter Material 3).
- Toda a memória do projeto fica aqui em texto puro, versionada no Git.

## Regras gerais
- Escreva código simples e documentação em pt-BR, direto ao ponto (listas curtas, sem textão).
- Mensagens de commit em pt-BR, curtas e diretas (sem formato robótico).
- Tags sempre em inglês e minúsculas, puxando só da lista que está em `docs/INDEX.md`.
- Memória não é diário nem log de chat: guarde só o que vale hoje e decisões que não devem ser desfeitas.
- Não invente pasta, módulo ou padrão que ainda não existe no código.

## Como pesquisar no projeto
Não saia lendo pastas inteiras pra "entender o repo". Faça sempre nesta ordem:
1. Abra `docs/INDEX.md`.
2. Filtre por tag ou resumo usando a busca do editor/terminal.
3. Leia só os arquivos que realmente têm a ver com a tarefa.

## Onde fica cada coisa
- `docs/INDEX.md` — índice geral (`Arquivo | Resumo | Tags`) e lista fixa de tags.
- `docs/arch/` — como o sistema funciona **hoje** (módulos, limites, contratos). Mudou o código, edita por cima; nada de empilhar histórico.
- `docs/decisions/` — ADRs curtos (máx. 15 linhas: contexto, decisão e trade-off) pra não voltar atrás em coisa já decidida.
- `tasks/` — rascunho temporário do que está sendo feito agora (micro-plano da feature).
- `docs/SANITIZE.md` — limpeza obrigatória quando terminar uma tarefa.

## Cabeçalho dos arquivos em `docs/`
Todo arquivo em `docs/arch/` e `docs/decisions/` começa com:
```yaml
---
summary: "Resumo técnico em 1 linha"
tags: [tag1, tag2] # máx. 4 tags, inglês, minúsculas, do docs/INDEX.md
---
```

## Ao terminar uma tarefa
- Rode o checklist de `docs/SANITIZE.md` antes de fechar o commit.
