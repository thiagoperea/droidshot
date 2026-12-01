# Sanitização (fim de tarefa)

Rode este checklist sempre que terminar uma feature ou mudança relevante:

1. **Limpar `tasks/`:** apague o arquivo da tarefa finalizada (ou arquive se ainda precisar consultar algo depois).
2. **Promover só o que fica:** se algo virou regra permanente, atualize `docs/arch/` (editando por cima) ou crie um ADR de até 15 linhas em `docs/decisions/`.
3. **Podar lixo:** remova trecho desatualizado, duplicado ou gambiarra temporária que não existe mais no código.
4. **Sincronizar o índice:** atualize a tabela em `docs/INDEX.md` com tudo que foi criado, alterado ou apagado.
5. **Arrumar tags:** se apareceu tag duplicada ou sinônima, converta de volta para a lista fixa em `docs/INDEX.md`.

## Lembrete rápido
- Não salve passo a passo do chat nem histórico de tentativas que deram errado (salvo quando virar ADR).
- Se nada mudou na arquitetura nem gerou decisão técnica, só apague a task e siga o jogo.
