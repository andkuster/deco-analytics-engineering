# Roadmap: DECO Analytics Engineering

Plano de construção do projeto, da infraestrutura às camadas curadas. Cada item corresponde a um ticket (`DECO-NNN`), desenvolvido numa branch própria e integrado à `main` por pull request.

**Legenda:** `[x]` concluído · `[ ]` pendente

## Pré-requisitos

Para rodar o projeto na sua máquina:

| Ferramenta | Para quê |
|---|---|
| **Git** | Versionamento |
| **Docker Desktop** (com WSL 2, no Windows) | Sobe Postgres, Airflow e dbt em containers |
| **Cliente SQL**: `psql` ou DBeaver | Consultar os bancos |
| **Python 3.11** | dbt e scripts de apoio |

Recursos recomendados: 4 GB de RAM livres para o Docker (exigência do Airflow) e virtualização habilitada na BIOS.

## Convenções

- **Branches:** `tipo/DECO-NNN-descricao-curta`, com `tipo` = `feat`, `fix`, `docs` ou `chore`.
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/pt-br/), com o ticket no escopo, por exemplo `feat(DECO-003): adiciona postgres ao compose`.
- **Decisões de arquitetura:** registradas como ADR em `docs/adr/`.

---

## Fase 0: fundação
- [x] **DECO-001**: preparar o ambiente (WSL 2, Docker Desktop, `psql`)
- [ ] **DECO-002**: repositório, `.gitignore` e roadmap

## Fase 1: Postgres no Docker
- [ ] **DECO-003**: `docker-compose` com Postgres na porta 5433 e os bancos `deco_prod` e `deco_dw` · ADR-001
- [ ] **DECO-004**: carga dos sistemas de origem em `deco_prod` via `load-postgres.sql`

## Fase 2: ingestão
- [ ] **DECO-005**: extração e carga completa de `deco_prod` para `deco_dw.raw`, com metadados de carga (`_loaded_at`, `_source`)

## Fase 3: Airflow
- [ ] **DECO-006**: Airflow no `docker-compose`
- [ ] **DECO-007**: DAG de ingestão orquestrando a carga para `raw`

## Fase 4: dbt staging
- [ ] **DECO-008**: setup do projeto dbt e `sources.yml` com testes de frescor e unicidade
- [ ] **DECO-009**: modelos `stg_*`: nomes, tipos, CNPJs, números de contrato e status padronizados

## Fase 5: dbt intermediate
- [ ] **DECO-010**: cadastro único de clientes, pedidos unificados dos dois ERPs e ciclo pedido → entrega → nota fiscal → atendimento

## Fase 6: dbt marts
- [ ] **DECO-011**: modelo dimensional (dimensões e fatos), testes de relacionamento e de regras de negócio, `dbt docs`

## Fase 7: orquestração completa
- [ ] **DECO-012**: DAG ponta a ponta (ingestão → `dbt build` → testes), com alertas em caso de falha
- [ ] **DECO-013**: carga incremental pelas colunas de data de alteração

## Fase 8: qualidade e CI
- [ ] **DECO-014**: testes customizados e relatório de qualidade dos dados de origem
- [ ] **DECO-015**: CI no GitHub Actions rodando o dbt a cada pull request
