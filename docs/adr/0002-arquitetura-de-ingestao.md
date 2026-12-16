# ADR-002: Ingestão para a camada raw com script Python

- **Status:** Proposto
- **Data:** 2026-12-15
- **Ticket:** DECO-006

## Contexto

Com o entendimento do desafio da empresa DECO e os bancos de dados de produção criados e populados, o próximo passo é levar esses dados para a camada `raw` do `deco_dw`, onde o dbt fará as transformações.

Como definido no [ADR-001](0001-dois-bancos-em-um-postgres.md), os dois são bancos separados, e o Postgres não consulta entre bancos: os dados precisam ser movidos por um processo de extração e carga (EL).

Esse processo precisa:

- copiar as 20 tabelas sem transformar os dados;
- registrar quando e de onde cada linha veio;
- poder ser executado de novo sem duplicar dados;
- ser orquestrável pelo Airflow (Fase 3);
- manter as credenciais fora do código.

A pergunta que fica então é: com que ferramenta fazer o EL?

## Decisão

Um script Python (`ingestion/extract_load.py`), usando a biblioteca `psycopg` 3:

- lê as tabelas dos schemas de origem no `deco_prod` e as grava em `deco_dw.raw`, com o nome `<sistema>_<tabela>` (ex.: `raw.crm_account`);
- mantém as colunas e os tipos da origem e acrescenta `_loaded_at` (momento da carga) e `_source` (tabela de origem);
- faz carga completa (*full refresh*) numa única transação: ou tudo é carregado, ou nada muda;
- lê host, porta, usuário e senha de variáveis de ambiente.

## Alternativas consideradas

1. **`postgres_fdw` ou `dblink`.** O `postgres_fdw` resolveria o nosso caso, pois os dois bancos estão no mesmo servidor, e é uma escolha legítima em empresas. Mas só funciona entre Postgres e Postgres, e a senha da origem fica guardada dentro do DW: quem acessa o DW pode chegar à produção. A lógica de ingestão também fica escondida no banco, difícil de versionar e testar. E, num ambiente real, as origens podem estar em diferentes fontes e bancos.

2. **`pg_dump` + restore.** Alternativa confiável que copiaria tudo para o DW, porém é feita para backup. Como pontos negativos, recriaria os schemas com os nomes originais (`crm`, não `raw.crm_account`), não adiciona `_loaded_at`/`_source` e é ruim de orquestrar tabela a tabela. O DW ficaria poluído de schemas diversos.

3. **Ferramenta pronta (Airbyte, Meltano, dlt).** Essa é uma alternativa utilizada como padrão em grandes empresas, porém o Airbyte exige mais infraestrutura: vários containers e muita memória. Nosso princípio aqui é justamente aprender e consolidar os fundamentos. Seria exagerado adotar essa arquitetura para um case de 20 tabelas; pode ser reavaliada se o número de fontes crescer.

O que nos faz escolher Python aqui é simular a ingestão real, em que a origem está em outro servidor ou tecnologia, e preparar a orquestração.

## Consequências

**Positivas**
- Com uma ingestão feita via Python, teremos controle total, com código versionado e testável.
- Funciona com qualquer origem.
- Integra direto com o Airflow.
- Os metadados (`_loaded_at` e `_source`) permitem auditar cada carga.

**Negativas**
- Teremos mais código para manter.
- Determinadas funcionalidades que as ferramentas facilitam, como incremental, retry e log, em Python precisarão ser construídas manualmente.
- A carga completa recopia tudo a cada execução: aceitável com 23 mil linhas, mas não escala (a carga incremental é o DECO-014).
- Durante a carga, as tabelas do `raw` ficam bloqueadas para leitura até o `COMMIT`.
- Se a origem mudar uma coluna, o script recria a tabela no `raw` com a estrutura nova, e os modelos do dbt podem quebrar. O chamado *schema drift*.