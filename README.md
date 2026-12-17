<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/DECO_horizontal_assinatura_negativo.svg">
    <img src="docs/assets/DECO_horizontal_assinatura_negativo.svg" alt="DECO: Materiais de Construção e Decoração" width="420">
  </picture>
</p>

# DECO: projeto de Analytics Engineering de ponta a ponta

> **Aviso:** a DECO é uma empresa **fictícia**. Todos os dados deste repositório (empresas, pessoas, CNPJs, e-mails, telefones, contratos e valores) são **sintéticos** e não representam nenhuma organização ou pessoa real. Os domínios de e-mail usam o sufixo reservado `.example`.

## A empresa

A **DECO Materiais de Construção e Decoração** é uma das maiores distribuidoras de **materiais de construção e decoração** do Brasil: atua *da fundação ao acabamento*. Ela abastece o varejo do setor (home centers, depósitos de materiais de construção, lojas de acabamento e redes de lojas) em todas as regiões do país.

O portfólio é formado por **marcas próprias**, organizadas em três categorias e doze linhas de produto:

| Marcas | 
|---|
| **Maneco**, **Pidinho**, **Marilda**, **Elvinha**,  **Mané** | 

| Categoria | Linhas de produto |
|---|---|
| Acabamento · Decoração · Kit Reforma | Pisos, Porcelanatos, Revestimentos, Tintas, Louças, Metais, Iluminação, Papel de Parede, Cortinas e Persianas, Tapetes, Argamassas, Ferramentas |

O ciclo comercial da DECO vai da prospecção do cliente ao pós-venda:

```
cliente (loja/rede) → contrato de fornecimento → pedido → faturamento e entrega → atendimento
```

Há alguns anos a DECO **incorporou uma distribuidora regional**. A operação dela continua rodando no sistema legado (**ERP B**), que não tem módulo de entrega e depende de um **sistema financeiro/logístico externo** para faturar e acompanhar as entregas. A operação principal roda no **ERP A**. O comercial usa um **CRM** e o pós-venda usa um **sistema de atendimento** com cadastro próprio de clientes.

O resultado é o cenário típico de uma empresa que cresceu por aquisição: **cinco sistemas, cada um com seu próprio cadastro, suas próprias chaves e suas próprias convenções**. Ninguém tem uma visão única do cliente nem do ciclo do pedido.

## O desafio

O time de dados da DECO precisa construir a camada analítica que permita acompanhar o ciclo **ponta a ponta**:

- Quem são os clientes, considerando que o mesmo cliente aparece em vários sistemas?
- Quanto foi contratado e quanto foi efetivamente pedido, faturado e entregue?
- Onde estão os gargalos de entrega, por ERP, região, transportadora e marca?
- Que problemas os clientes relatam no pós-venda, e a quais pedidos eles se referem?

Os dados brutos **não estão limpos**. Eles trazem os problemas reais de integração entre sistemas. Veja [`docs/desafios_de_dados.md`](docs/desafios_de_dados.md).

## Os sistemas de origem

| Sistema | Schema (`deco_prod`) | Responsabilidade | Conteúdo |
|---|---|---|---|
| **CRM** | `crm` | Equipe comercial | Clientes, usuários internos, contratos de fornecimento, catálogo de produtos |
| **ERP A** | `erp_a` | Operação principal | Clientes, vendedores, pedidos, itens, entregas e notas fiscais (fluxo completo) |
| **ERP B** | `erp_b` | Operação legada (distribuidora incorporada) | Clientes, vendedores, pedidos e itens (sem entrega) |
| **Financeiro** | `fin` | Faturamento e logística do ERP B | Notas fiscais e status de entrega dos pedidos do ERP B |
| **Atendimento** | `support` | Pós-venda | Cadastro próprio de organizações e usuários, tickets e tags |

### Tabelas e volumes

| Tabela | Arquivo | Linhas |
|---|---|---:|
| `crm.users` | `data/crm_user.csv` | 40 |
| `crm.account` | `data/crm_account.csv` | 360 |
| `crm.product` | `data/crm_product.csv` | 60 |
| `crm.service_contract` | `data/crm_service_contract.csv` | 380 |
| `crm.contract_line_item` | `data/crm_contract_line_item.csv` | 1.400 |
| `erp_a.salesperson` | `data/erp_a_salesperson.csv` | 25 |
| `erp_a.customer` | `data/erp_a_customer.csv` | 268 |
| `erp_a.sales_order` | `data/erp_a_sales_order.csv` | 1.800 |
| `erp_a.sales_order_item` | `data/erp_a_sales_order_item.csv` | 5.400 |
| `erp_a.delivery` | `data/erp_a_delivery.csv` | 1.500 |
| `erp_a.invoice` | `data/erp_a_invoice.csv` | 1.457 |
| `erp_b.vendedor` | `data/erp_b_vendedor.csv` | 20 |
| `erp_b.cliente` | `data/erp_b_cliente.csv` | 253 |
| `erp_b.pedido` | `data/erp_b_pedido.csv` | 1.200 |
| `erp_b.item_pedido` | `data/erp_b_item_pedido.csv` | 2.929 |
| `fin.nota_fiscal` | `data/fin_nota_fiscal.csv` | 964 |
| `support.organization` | `data/support_organization.csv` | 310 |
| `support.users` | `data/support_user.csv` | 480 |
| `support.ticket` | `data/support_ticket.csv` | 1.500 |
| `support.ticket_tag` | `data/support_ticket_tag.csv` | 3.000 |

Os dados cobrem de **janeiro de 2022 a dezembro de 2025**. O dicionário completo de colunas está em [`docs/dicionario_de_dados.md`](docs/dicionario_de_dados.md).

### Diagrama dos sistemas de origem

```mermaid
erDiagram
    %% ============== CRM ==============
    crm_users ||--o{ crm_account : "OwnerId"
    crm_account ||--o{ crm_service_contract : "AccountId"
    crm_service_contract ||--o{ crm_contract_line_item : "ServiceContractId"
    crm_product ||--o{ crm_contract_line_item : "ProductId"

    %% ============== ERP A ==============
    erp_a_customer ||--o{ erp_a_sales_order : "CardCode"
    erp_a_salesperson ||--o{ erp_a_sales_order : "SlpCode"
    erp_a_sales_order ||--o{ erp_a_sales_order_item : "DocEntry"
    erp_a_sales_order ||--o{ erp_a_delivery : "BaseEntry"
    erp_a_sales_order ||--o{ erp_a_invoice : "BaseEntry"

    %% ============== ERP B ==============
    erp_b_cliente ||--o{ erp_b_pedido : "id_cliente"
    erp_b_vendedor ||--o{ erp_b_pedido : "id_vendedor"
    erp_b_pedido ||--o{ erp_b_item_pedido : "id_pedido"

    %% ============== Financeiro ==============
    erp_b_pedido ||--o{ fin_nota_fiscal : "id_pedido_erp_b"

    %% ============== Atendimento ==============
    support_organization ||--o{ support_ticket : "organization_id"
    support_users ||--o{ support_ticket : "requester_id / assignee_id"
    support_ticket ||--o{ support_ticket_tag : "ticket_id"

    %% ============== Entre sistemas (pistas) ==============
    crm_account }o--o{ erp_a_customer : "CNPJ"
    crm_account }o--o{ erp_b_cliente : "CNPJ"
    crm_account }o--o{ support_organization : "CNPJ"
    crm_service_contract }o--o{ erp_a_sales_order : "ContractNumber ↔ NumAtCard"
    crm_service_contract }o--o{ erp_b_pedido : "ContractNumber ↔ num_contrato"
    erp_a_sales_order }o--o{ support_ticket : "custom_field_order_ref"
    erp_b_pedido }o--o{ support_ticket : "custom_field_order_ref"
```

As relações **entre sistemas** são pistas, não chaves garantidas: descobrir como (e se) elas fecham faz parte do trabalho.

## O projeto

Construir, de ponta a ponta, a plataforma analítica da DECO: da ingestão dos dados brutos até as camadas curadas, prontas para consumo por BI e por análises.

### Stack

| Ferramenta | Papel |
|---|---|
| **PostgreSQL** | Dois bancos: `deco_prod` simula os sistemas de origem; `deco_dw` é o data warehouse analítico |
| **Airflow** | Orquestração: extração e carga (EL) de `deco_prod` para `deco_dw.raw` e execução do dbt |
| **dbt** | Transformação, testes de qualidade, documentação e linhagem dentro do `deco_dw` |
| **Docker / Docker Compose** | Ambiente reprodutível: Postgres, Airflow e dbt sobem com um comando |
| **Git / GitHub** | Versionamento, revisão de código e (opcionalmente) CI rodando `dbt build` |

### Arquitetura

```mermaid
flowchart LR
    subgraph origem["deco_prod (Postgres): sistemas de origem"]
        crm[(crm)]
        erpa[(erp_a)]
        erpb[(erp_b)]
        fin[(fin)]
        sup[(support)]
    end

    subgraph dw["deco_dw (Postgres): data warehouse"]
        raw[raw<br/>cópia fiel das origens]
        stg[staging<br/>limpeza e padronização]
        int[intermediate<br/>integração entre sistemas]
        marts[marts<br/>dimensões e fatos]
    end

    csv[/CSVs em data/] -->|load-postgres.sql| origem
    origem -->|Airflow: extração e carga| raw
    raw -->|dbt| stg --> int --> marts
    marts --> bi[BI / análises]
```

### Camadas do data warehouse

| Camada | Schema | O que faz |
|---|---|---|
| **Raw** | `raw` | Cópia fiel das tabelas de origem, sem transformação, com metadados de carga (`_loaded_at`, `_source`) |
| **Staging** | `staging` | Um modelo por tabela de origem: renomeação para snake_case, tipagem, limpeza de formatos, padronização de valores e status |
| **Intermediate** | `intermediate` | Integração entre sistemas: resolução de identidade de clientes, unificação de pedidos dos dois ERPs, ligação pedido ↔ contrato ↔ entrega ↔ ticket |
| **Marts** | `marts` | Modelo dimensional para consumo: dimensões (`dim_cliente`, `dim_produto`, `dim_vendedor`, `dim_data`) e fatos (`fct_contratos`, `fct_pedidos`, `fct_itens_pedido`, `fct_entregas`, `fct_tickets`) |

### Roadmap

O plano de construção, com o progresso de cada etapa, está em [ROADMAP.md](ROADMAP.md).

### Estrutura de repositório sugerida

```
deco-analytics-engineering/
├── data/                    # CSVs dos sistemas de origem (inicialmente no git ignore)
├── docs/                    # dicionário de dados, desafios, decisões de modelagem
│   └── adr/                 # registros de decisões de arquitetura (ADRs)
├── docker/
│   └── postgres/
│       └── init/            # scripts executados na primeira subida do banco
├── load-postgres.sql        # cria e popula o banco de produção simulado
├── ingestion/               # extração e carga de deco_prod para deco_dw.raw
├── requirements.txt         # dependências Python
├── .env.example             # modelo das variáveis de ambiente (copiar para .env)
├── docker-compose.yml
├── airflow/
│   └── dags/
├── dbt/
│   ├── models/
│   │   ├── staging/
│   │   ├── intermediate/
│   │   └── marts/
│   ├── seeds/               # tabelas de mapeamento (ex.: status, de-para)
│   ├── tests/
│   └── dbt_project.yml
├── README.md
└── ROADMAP.md
```

## Como começar

### Pré-requisitos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (no Windows, com WSL 2)
- Cliente `psql` (vem com a instalação do PostgreSQL)
- Python 3.11 (para o script de ingestão)

### 1. Subir o ambiente

```bash
# criar o seu arquivo de variáveis a partir do modelo
# (depois, abra o .env e troque a senha)
cp .env.example .env

# subir o Postgres em segundo plano (porta 5433)
docker compose up -d

# aguardar até o STATUS aparecer como "healthy"
docker compose ps

# conferir se os bancos deco_prod e deco_dw foram criados
psql -h localhost -p 5433 -U deco -l
```

Na primeira subida, o script em `docker/postgres/init/` cria dois bancos: `deco_prod`, que simula os sistemas de origem, e `deco_dw`, o data warehouse. O motivo de serem dois bancos, e não dois schemas, está no [ADR-001](docs/adr/0001-dois-bancos-em-um-postgres.md).

O container usa a porta **5433** para não conflitar com um PostgreSQL que já esteja instalado na máquina (porta padrão 5432).

Para parar e retomar o ambiente:

```bash
docker compose down     # remove o container; os dados continuam no volume
docker compose up -d    # sobe de novo, com os dados preservados
```

### 2. Carregar os dados de origem

> ℹ️ Os CSVs dos sistemas de origem ainda **não estão publicados** neste repositório (mas podem ser solicitados em caso de forks). Os passos abaixo documentam a carga para quando os dados estiverem disponíveis.

Com o ambiente no ar e os CSVs em `data/`, rode a partir da raiz do repositório:

```bash
psql -h localhost -p 5433 -U deco -d deco_prod -f load-postgres.sql
```

O script recria os cinco schemas (`crm`, `erp_a`, `erp_b`, `fin`, `support`), carrega as 20 tabelas e, no final, imprime a contagem de linhas de cada uma para conferência. As colunas mantêm o padrão de nomes de cada sistema de origem: as colunas em CamelCase (CRM e ERP A) precisam de aspas duplas nas consultas, por exemplo `SELECT "DocEntry", "CardCode" FROM erp_a.sales_order;`.

O script é idempotente: pode ser executado de novo a qualquer momento e o resultado é sempre o mesmo.

### 3. Ingestão para o `deco_dw`

Com o `deco_prod` carregado, crie o ambiente Python e rode a ingestão a partir da raiz do repositório:

```bash
python -m venv .venv
source .venv/bin/activate        # Windows (PowerShell): .venv\Scripts\Activate.ps1
pip install -r requirements.txt

python ingestion/extract_load.py
```

O script copia as 20 tabelas do `deco_prod` para o schema `raw` do `deco_dw` (ex.: `crm.account` → `raw.crm_account`), sem transformar os dados, e acrescenta as colunas `_loaded_at` e `_source`. A carga é completa, idempotente e roda numa única transação: ou todas as tabelas são carregadas, ou nada muda. Os detalhes estão em [`ingestion/README.md`](ingestion/README.md), e o motivo da abordagem no [ADR-002](docs/adr/0002-arquitetura-de-ingestao.md).

## Documentação

- [`docs/dicionario_de_dados.md`](docs/dicionario_de_dados.md): todas as tabelas e colunas dos sistemas de origem.
- [`docs/desafios_de_dados.md`](docs/desafios_de_dados.md): os tipos de problema que o projeto precisa enfrentar.
- [`ingestion/README.md`](ingestion/README.md): como funciona o script de ingestão para a camada raw.
