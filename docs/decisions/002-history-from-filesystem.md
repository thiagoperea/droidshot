---
summary: "Histórico lê PNGs direto da pasta de saída em vez de manter banco ou índice próprio"
tags: [decision, arch, ui]
---
# 002: Histórico direto do sistema de arquivos
- **Contexto:** A aba Histórico precisa listar, visualizar e excluir screenshots salvos pelo app.
- **Decisão:** `CaptureFiles.listCaptures` varre os `.png` da pasta configurada ordenados por `modifiedAt` decrescente, sem SQLite nem arquivo de índice separado.
- **Trade-off:** Zero risco de dessincronia se o usuário apagar ou mover arquivos no Explorer/Finder; em pastas com milhares de arquivos a listagem pode exigir paginação no futuro.
