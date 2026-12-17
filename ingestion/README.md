# Ingestão: `deco_prod` → `deco_dw.raw`

O script [`extract_load.py`](extract_load.py) faz o **EL** (*extract, load*) do projeto: copia as 20 tabelas dos sistemas de origem para a camada `raw` do data warehouse, **sem transformar nada**. As transformações são feitas depois, pelo dbt.

O porquê de ser um script Python, e não `postgres_fdw`, `pg_dump` ou uma ferramenta pronta, está no [ADR-002](../docs/adr/0002-arquitetura-de-ingestao.md).

## Visão geral

```mermaid
flowchart LR
    subgraph PROD["deco_prod (origem, somente leitura)"]
        crm["crm<br/>5 tabelas"]
        erpa["erp_a<br/>6 tabelas"]
        erpb["erp_b<br/>4 tabelas"]
        fin["fin<br/>1 tabela"]
        sup["support<br/>4 tabelas"]
    end

    S(["extract_load.py"])

    subgraph DW["deco_dw"]
        raw["raw<br/>20 tabelas<br/>+ _loaded_at, _source"]
    end

    crm --> S
    erpa --> S
    erpb --> S
    fin --> S
    sup --> S
    S -->|COPY| raw
```

Os dois bancos ficam no mesmo container Postgres, mas o Postgres **não consulta entre bancos** ([ADR-001](../docs/adr/0001-dois-bancos-em-um-postgres.md)). Por isso o script abre **duas conexões** e faz a ponte entre elas.

## Como rodar

Pré-requisitos: container de pé (`docker compose up -d`) e `deco_prod` carregado (seção 2 do [README](../README.md)).

```powershell
# na raiz do repositório
python -m venv .venv
.venv\Scripts\Activate.ps1          # Linux/macOS: source .venv/bin/activate
python -m pip install -r requirements.txt

python ingestion/extract_load.py
```

### Configuração

O script lê as variáveis de ambiente, ou o `.env` da raiz do repositório. Variáveis já definidas no ambiente têm prioridade sobre o `.env`.

| Variável | Padrão | Uso |
|---|---|---|
| `POSTGRES_HOST` | `localhost` | Servidor. Dentro do Airflow será `postgres` |
| `POSTGRES_PORT` | `5433` | Porta. Dentro do Airflow será `5432` |
| `POSTGRES_USER` | obrigatória | Usuário |
| `POSTGRES_PASSWORD` | obrigatória | Senha |

Se faltar usuário ou senha, o script para na hora com `KeyError` (*fail fast*), em vez de tentar conectar com um valor inventado.

### Saída esperada

```
  crm.account                  -> raw.crm_account:    360 linhas
  crm.contract_line_item       -> raw.crm_contract_line_item:   1400 linhas
  ...
  support.users                -> raw.support_users:    480 linhas

20 tabelas, 23346 linhas carregadas em 1.2s
```

O tempo varia de máquina para máquina.

## Fluxo de execução

O que a função `main()` faz, passo a passo:

```mermaid
flowchart TD
    A["Lê o .env"] --> B["Abre 2 conexões:<br/>src = deco_prod · dst = deco_dw"]
    B --> C["src: somente leitura +<br/>REPEATABLE READ (foto da origem)"]
    C --> D["dst: CREATE SCHEMA IF NOT EXISTS raw"]
    D --> E["list_tables: descobre as tabelas da origem"]
    E --> F{"Ainda há<br/>tabela?"}
    F -->|sim| G["list_columns: colunas e tipos exatos"]
    G --> H["recreate_raw_table:<br/>DROP + CREATE no raw"]
    H --> I["copy_table: COPY origem → raw"]
    I --> J{"Linhas no raw =<br/>linhas na origem?"}
    J -->|sim| F
    J -->|não| X["RuntimeError"]
    F -->|não| K["COMMIT: as 20 tabelas<br/>aparecem de uma vez"]
    K --> L["Imprime o resumo"]
    X --> R["ROLLBACK: o raw fica<br/>exatamente como estava"]
    R --> Z["Sai com erro<br/>(o Airflow verá a falha)"]
```

Tudo o que o script grava no `deco_dw` acontece **numa única transação**. Ou as 20 tabelas são carregadas, ou nada muda.

## Mapa das funções

```
main()
 ├── connect("deco_prod") ──► src
 ├── connect("deco_dw")   ──► dst
 ├── list_tables(src)                    → [("crm", "account"), ...]
 └── para cada tabela:
      ├── list_columns(src, ...)         → [("Id", "character varying"), ...]
      ├── recreate_raw_table(dst, ...)   → raw.crm_account (vazia)
      ├── copy_table(src, dst, ...)      → linhas carregadas
      │    └── count_rows(dst, ...)
      └── count_rows(src, ...)           → linhas esperadas
```

| Função | Recebe | Devolve | Em uma frase |
|---|---|---|---|
| `connect` | nome do banco | conexão | Conecta usando as variáveis de ambiente |
| `list_tables` | conexão da origem | lista de `(schema, tabela)` | Descobre as tabelas pelo `information_schema` |
| `list_columns` | conexão, schema, tabela | lista de `(coluna, tipo)` | Lê os tipos **exatos** pelo `pg_catalog` |
| `recreate_raw_table` | conexão do destino, tabela, colunas | nome da tabela no `raw` | Apaga e recria a tabela com os metadados |
| `copy_table` | as duas conexões, tabela, colunas | linhas no destino | Copia os dados em fluxo via `COPY` |
| `count_rows` | conexão, tabela | número de linhas | `SELECT count(*)` |
| `main` | nada | nada | Orquestra tudo e valida |

### Constantes

| Nome | Valor | Para quê |
|---|---|---|
| `SOURCE_DB` | `deco_prod` | Banco de origem |
| `TARGET_DB` | `deco_dw` | Banco de destino |
| `SOURCE_SCHEMAS` | `crm`, `erp_a`, `erp_b`, `fin`, `support` | Quais schemas da origem são copiados |

## Como uma tabela é copiada

Os dados passam **em pedaços** da origem para o destino, sem que a tabela inteira fique na memória do Python. É o mesmo `COPY` usado pelo `\copy` do `load-postgres.sql`, só que ligando dois bancos:

```mermaid
sequenceDiagram
    participant P as deco_prod
    participant S as extract_load.py
    participant D as deco_dw

    S->>D: DROP TABLE IF EXISTS raw.crm_account
    S->>D: CREATE TABLE raw.crm_account (colunas da origem + metadados)
    S->>P: COPY crm.account TO STDOUT
    S->>D: COPY raw.crm_account FROM STDIN
    loop até acabar
        P-->>S: pedaço de dados
        S-->>D: mesmo pedaço
    end
    S->>D: SELECT count(*)
    S->>P: SELECT count(*)
    Note over S: compara as contagens
```

## Como fica uma tabela no `raw`

| Origem | Destino |
|---|---|
| `crm.account` | `raw.crm_account` |
| `erp_b.pedido` | `raw.erp_b_pedido` |
| `<schema>.<tabela>` | `raw.<schema>_<tabela>` |

- **Colunas:** as mesmas da origem, com o mesmo nome e o mesmo tipo, inclusive o CamelCase do CRM e do ERP A (`"CreatedDate"` precisa de aspas nas consultas).
- **Metadados acrescentados ao fim:**

  | Coluna | Tipo | Conteúdo |
  |---|---|---|
  | `_loaded_at` | `timestamptz` | Início da transação de carga, **igual em todas as tabelas de uma mesma execução** (identifica o lote) |
  | `_source` | `text` | Tabela de origem, ex.: `crm.account` |

  As duas são preenchidas por `DEFAULT`: o `COPY` envia só as colunas da origem, e o Postgres completa o resto.
- **Sem chave primária e sem nenhuma outra restrição:** o `raw` é uma cópia fiel. Duplicatas e órfãos da origem chegam como estão e são detectados pelos testes do dbt, não pela carga.

## Garantias

| Garantia | Como |
|---|---|
| **Idempotência** | Cada tabela é recriada (`DROP` + `CREATE`). Rodar duas vezes dá o mesmo resultado, sem duplicar linhas |
| **Atomicidade** | Uma única transação no `deco_dw`. Qualquer erro faz `ROLLBACK` de tudo |
| **Origem intacta** | A conexão com o `deco_prod` é somente leitura; o Postgres recusa qualquer escrita |
| **Consistência** | `REPEATABLE READ`: as 20 tabelas são lidas da mesma "foto" da origem, mesmo que ela mude durante a carga |
| **Completude** | Contagem da origem = contagem do destino em cada tabela, senão a carga falha |
| **Segurança** | Nenhuma credencial no código; nomes de tabela e coluna montados com `psycopg.sql`, nunca com f-string |

## Limitações conhecidas

- **Carga completa:** recopia tudo a cada execução. Serve para 23 mil linhas, mas não escala. A carga incremental é o DECO-014.
- **Bloqueio durante a carga:** as tabelas do `raw` ficam bloqueadas para leitura até o `COMMIT`.
- ***Schema drift*:** se uma coluna mudar na origem, a tabela do `raw` muda junto na próxima carga, e os modelos do dbt podem quebrar.
- **Tabela removida da origem:** continua no `raw` com os dados da última carga. O script recria só o que encontra.

## Consultas úteis

No DBeaver, conectado no **`deco_dw`**. O Postgres não aceita `deco_dw.raw.tabela` a partir de outro banco.

```sql
-- Tabelas do raw
SELECT table_name FROM information_schema.tables WHERE table_schema = 'raw' ORDER BY 1;

-- Quando foi a última carga, e de onde veio
SELECT _source, _loaded_at, count(*) FROM raw.crm_account GROUP BY 1, 2;
```
