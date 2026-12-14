-- =============================================================================
-- DECO - Banco de producao simulado (sistemas de origem)
-- Cria um schema por sistema de origem, as tabelas e importa os CSVs de data/.
--
-- Uso (executar a partir da raiz do repositorio, onde fica a pasta data/):
--   1. subir o container:    docker compose up -d
--      (o banco deco_prod é criado automaticamente na primeira subida)
--   2. rodar a carga:        psql -h localhost -p 5433 -U deco -d deco_prod -f load-postgres.sql
--      (usuario e senha definidos no .env; porta 5433 = container)
--
-- Com Docker (pasta montada em /deco no container):
--   docker exec -w /deco <container> psql -U postgres -d deco_prod -f load-postgres.sql
--
-- Observacoes:
--   * O script é idempotente: recria os schemas a cada execucao (DROP ... CASCADE).
--   * Os nomes de colunas preservam o padrao de cada sistema de origem
--     (CamelCase no CRM/ERP A, snake_case no ERP B/financeiro/atendimento),
--     por isso as colunas CamelCase precisam de aspas duplas nas consultas.
--   * Apenas chaves primarias sao declaradas. Não há foreign keys: assim como
--     em muitos sistemas legados, a integridade referencial não é garantida.
--   * \copy é um comando do psql (le o arquivo do lado do cliente).
-- =============================================================================

\set ON_ERROR_STOP on
SET client_encoding = 'UTF8';

BEGIN;

DROP SCHEMA IF EXISTS crm CASCADE;
CREATE SCHEMA crm;
COMMENT ON SCHEMA crm IS 'CRM - equipe comercial';
DROP SCHEMA IF EXISTS erp_a CASCADE;
CREATE SCHEMA erp_a;
COMMENT ON SCHEMA erp_a IS 'ERP A - operação da distribuidora principal';
DROP SCHEMA IF EXISTS erp_b CASCADE;
CREATE SCHEMA erp_b;
COMMENT ON SCHEMA erp_b IS 'ERP B - operação legada (distribuidora incorporada)';
DROP SCHEMA IF EXISTS fin CASCADE;
CREATE SCHEMA fin;
COMMENT ON SCHEMA fin IS 'Sistema financeiro/logístico do ERP B';
DROP SCHEMA IF EXISTS support CASCADE;
CREATE SCHEMA support;
COMMENT ON SCHEMA support IS 'Sistema de atendimento pós-venda';

-- ============== CRM - equipe comercial ==============

CREATE TABLE crm.users (
    "Id" VARCHAR,
    "Name" VARCHAR,
    "Email" VARCHAR,
    "ProfileName" VARCHAR,
    "IsActive" BOOLEAN,
    "CreatedDate" TIMESTAMP,
    "LastModifiedDate" TIMESTAMP,
    PRIMARY KEY ("Id")
);
COMMENT ON TABLE crm.users IS 'Usuários internos do CRM (comercial, CS, admin)';
\copy crm.users FROM 'data/crm_user.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE crm.account (
    "Id" VARCHAR,
    "Name" VARCHAR,
    "RazaoSocial__c" VARCHAR,
    "CNPJ__c" VARCHAR,
    "Type" VARCHAR,
    "ParentId" VARCHAR,
    "Phone" VARCHAR,
    "BillingCity" VARCHAR,
    "BillingState" VARCHAR,
    "SalesModality__c" VARCHAR,
    "Segment__c" VARCHAR,
    "OwnerId" VARCHAR,
    "IsDeleted" BOOLEAN,
    "CreatedDate" TIMESTAMP,
    "LastModifiedDate" TIMESTAMP,
    PRIMARY KEY ("Id")
);
COMMENT ON TABLE crm.account IS 'Clientes (lojas e redes de lojas) cadastrados pelo comercial';
\copy crm.account FROM 'data/crm_account.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE crm.product (
    "Id" VARCHAR,
    "ProductCode" VARCHAR,
    "Name" VARCHAR,
    "Brand__c" VARCHAR,
    "MaterialType__c" VARCHAR,
    "IsActive" BOOLEAN,
    "CreatedDate" TIMESTAMP,
    PRIMARY KEY ("Id")
);
COMMENT ON TABLE crm.product IS 'Catálogo de produtos das marcas DECO';
\copy crm.product FROM 'data/crm_product.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE crm.service_contract (
    "Id" BIGINT,
    "ContractNumber" VARCHAR,
    "Name" VARCHAR,
    "AccountId" VARCHAR,
    "OwnerId" VARCHAR,
    "Status" VARCHAR,
    "StartDate" DATE,
    "EndDate" DATE,
    "Brand__c" VARCHAR,
    "GrandTotal" NUMERIC(14,2),
    "TotalPrice" NUMERIC(14,2),
    "Discount" NUMERIC(8,4),
    "MarketingModel__c" VARCHAR,
    "IsDeleted" BOOLEAN,
    "CreatedDate" TIMESTAMP,
    "LastModifiedDate" TIMESTAMP,
    PRIMARY KEY ("Id")
);
COMMENT ON TABLE crm.service_contract IS 'Contratos de fornecimento firmados com clientes';
\copy crm.service_contract FROM 'data/crm_service_contract.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE crm.contract_line_item (
    "Id" VARCHAR,
    "ServiceContractId" BIGINT,
    "ProductId" VARCHAR,
    "MaterialType__c" VARCHAR,
    "ProductLine__c" VARCHAR,
    "Segment__c" VARCHAR,
    "Quantity" BIGINT,
    "UnitPrice" NUMERIC(14,2),
    "Discount" NUMERIC(8,4),
    "TotalPrice" NUMERIC(14,2),
    "CreatedDate" TIMESTAMP,
    PRIMARY KEY ("Id")
);
COMMENT ON TABLE crm.contract_line_item IS 'Itens (produtos) de cada contrato';
\copy crm.contract_line_item FROM 'data/crm_contract_line_item.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- ============== ERP A - operação da distribuidora principal ==============

CREATE TABLE erp_a.salesperson (
    "SlpCode" BIGINT,
    "SlpName" VARCHAR,
    "Memo" VARCHAR,
    "Active" VARCHAR,
    PRIMARY KEY ("SlpCode")
);
COMMENT ON TABLE erp_a.salesperson IS 'Vendedores do ERP A';
\copy erp_a.salesperson FROM 'data/erp_a_salesperson.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_a.customer (
    "CardCode" VARCHAR,
    "CardName" VARCHAR,
    "CNPJ" VARCHAR,
    "City" VARCHAR,
    "State" VARCHAR,
    "Phone1" VARCHAR,
    "E_Mail" VARCHAR,
    "SlpCode" BIGINT,
    "CreateDate" DATE,
    "UpdateDate" DATE,
    PRIMARY KEY ("CardCode")
);
COMMENT ON TABLE erp_a.customer IS 'Cadastro de clientes do ERP A';
\copy erp_a.customer FROM 'data/erp_a_customer.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_a.sales_order (
    "DocEntry" BIGINT,
    "DocNum" BIGINT,
    "CardCode" VARCHAR,
    "NumAtCard" VARCHAR,
    "DocDate" DATE,
    "DocDueDate" DATE,
    "DocStatus" VARCHAR,
    "Cancelled" VARCHAR,
    "Comments" VARCHAR,
    "SlpCode" BIGINT,
    "CreateDate" DATE,
    "UpdateDate" DATE,
    PRIMARY KEY ("DocEntry")
);
COMMENT ON TABLE erp_a.sales_order IS 'Pedidos de venda do ERP A (cabeçalho)';
\copy erp_a.sales_order FROM 'data/erp_a_sales_order.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_a.sales_order_item (
    "DocEntry" BIGINT,
    "LineNum" BIGINT,
    "ItemCode" VARCHAR,
    "ItemName" VARCHAR,
    "Quantity" BIGINT,
    "DelivrdQty" BIGINT,
    "OpenQty" BIGINT,
    "ShipDate" DATE,
    "LineStatus" VARCHAR,
    "Price" NUMERIC(14,2),
    "LineTotal" NUMERIC(14,2),
    PRIMARY KEY ("DocEntry", "LineNum")
);
COMMENT ON TABLE erp_a.sales_order_item IS 'Itens dos pedidos de venda do ERP A';
\copy erp_a.sales_order_item FROM 'data/erp_a_sales_order_item.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_a.delivery (
    "DocEntry" BIGINT,
    "DocNum" BIGINT,
    "CardCode" VARCHAR,
    "BaseEntry" BIGINT,
    "DocDate" DATE,
    "DocStatus" VARCHAR,
    "Cancelled" VARCHAR,
    "CreateDate" DATE,
    PRIMARY KEY ("DocEntry")
);
COMMENT ON TABLE erp_a.delivery IS 'Entregas do ERP A';
\copy erp_a.delivery FROM 'data/erp_a_delivery.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_a.invoice (
    "DocEntry" BIGINT,
    "DocNum" BIGINT,
    "CardCode" VARCHAR,
    "BaseEntry" BIGINT,
    "DocDate" DATE,
    "DocTotal" NUMERIC(14,2),
    "VatSum" NUMERIC(14,2),
    "Cancelled" VARCHAR,
    "CreateDate" DATE,
    PRIMARY KEY ("DocEntry")
);
COMMENT ON TABLE erp_a.invoice IS 'Notas fiscais do ERP A';
\copy erp_a.invoice FROM 'data/erp_a_invoice.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- ============== ERP B - operação legada (distribuidora incorporada) ==============

CREATE TABLE erp_b.vendedor (
    "id_vendedor" BIGINT,
    "nome" VARCHAR,
    "email" VARCHAR,
    "regiao" VARCHAR,
    "ativo" VARCHAR,
    PRIMARY KEY ("id_vendedor")
);
COMMENT ON TABLE erp_b.vendedor IS 'Vendedores do ERP B (legado)';
\copy erp_b.vendedor FROM 'data/erp_b_vendedor.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_b.cliente (
    "id_cliente" BIGINT,
    "nome_cliente" VARCHAR,
    "cnpj" VARCHAR,
    "cidade" VARCHAR,
    "estado" VARCHAR,
    "email" VARCHAR,
    "id_vendedor" BIGINT,
    "dt_cadastro" DATE,
    "dt_atualizacao" DATE,
    PRIMARY KEY ("id_cliente")
);
COMMENT ON TABLE erp_b.cliente IS 'Cadastro de clientes do ERP B (legado)';
\copy erp_b.cliente FROM 'data/erp_b_cliente.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_b.pedido (
    "id_pedido" BIGINT,
    "id_cliente" BIGINT,
    "num_contrato" VARCHAR,
    "dt_pedido" DATE,
    "dt_entrega_prevista" DATE,
    "status" VARCHAR,
    "id_vendedor" BIGINT,
    "dt_criacao" TIMESTAMP,
    "dt_atualizacao" TIMESTAMP,
    PRIMARY KEY ("id_pedido")
);
COMMENT ON TABLE erp_b.pedido IS 'Pedidos do ERP B (legado)';
\copy erp_b.pedido FROM 'data/erp_b_pedido.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE erp_b.item_pedido (
    "id_item" BIGINT,
    "id_pedido" BIGINT,
    "cod_produto" VARCHAR,
    "desc_produto" VARCHAR,
    "qtd_pedida" BIGINT,
    "preco_unitario" NUMERIC(14,2),
    "dt_criacao" TIMESTAMP,
    PRIMARY KEY ("id_item")
);
COMMENT ON TABLE erp_b.item_pedido IS 'Itens dos pedidos do ERP B';
\copy erp_b.item_pedido FROM 'data/erp_b_item_pedido.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- ============== Sistema financeiro/logístico do ERP B ==============

CREATE TABLE fin.nota_fiscal (
    "id_nf" BIGINT,
    "numero_nf" VARCHAR,
    "serie_nf" BIGINT,
    "id_pedido_erp_b" BIGINT,
    "cnpj_cliente" VARCHAR,
    "nome_cliente" VARCHAR,
    "dt_emissao" DATE,
    "valor_total" NUMERIC(14,2),
    "valor_impostos" NUMERIC(14,2),
    "cnpj_transportadora" VARCHAR,
    "nome_transportadora" VARCHAR,
    "codigo_rastreio" VARCHAR,
    "dt_prevista_entrega" DATE,
    "dt_entrega_real" DATE,
    "status_entrega" VARCHAR,
    "qtd_entregue" BIGINT,
    "dt_criacao" TIMESTAMP,
    PRIMARY KEY ("id_nf")
);
COMMENT ON TABLE fin.nota_fiscal IS 'Notas fiscais e status de entrega dos pedidos do ERP B';
\copy fin.nota_fiscal FROM 'data/fin_nota_fiscal.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- ============== Sistema de atendimento pós-venda ==============

CREATE TABLE support.organization (
    "id" BIGINT,
    "name" VARCHAR,
    "details" VARCHAR,
    "external_id" VARCHAR,
    "domain_names" VARCHAR,
    "created_at" TIMESTAMP,
    "updated_at" TIMESTAMP,
    PRIMARY KEY ("id")
);
COMMENT ON TABLE support.organization IS 'Organizações (clientes) no sistema de atendimento';
\copy support.organization FROM 'data/support_organization.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE support.users (
    "id" BIGINT,
    "name" VARCHAR,
    "email" VARCHAR,
    "phone" VARCHAR,
    "organization_id" BIGINT,
    "role" VARCHAR,
    "is_active" BOOLEAN,
    "created_at" TIMESTAMP,
    "updated_at" TIMESTAMP,
    PRIMARY KEY ("id")
);
COMMENT ON TABLE support.users IS 'Usuários do atendimento (agentes e solicitantes)';
\copy support.users FROM 'data/support_user.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE support.ticket (
    "id" BIGINT,
    "subject" VARCHAR,
    "description" VARCHAR,
    "status" VARCHAR,
    "priority" VARCHAR,
    "type" VARCHAR,
    "requester_id" BIGINT,
    "submitter_id" BIGINT,
    "assignee_id" BIGINT,
    "organization_id" BIGINT,
    "tags" VARCHAR,
    "custom_field_order_ref" BIGINT,
    "custom_field_cnpj" VARCHAR,
    "satisfaction_score" VARCHAR,
    "satisfaction_comment" VARCHAR,
    "created_at" TIMESTAMP,
    "updated_at" TIMESTAMP,
    "solved_at" TIMESTAMP,
    "due_at" TIMESTAMP,
    PRIMARY KEY ("id")
);
COMMENT ON TABLE support.ticket IS 'Tickets de suporte pós-venda';
\copy support.ticket FROM 'data/support_ticket.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

CREATE TABLE support.ticket_tag (
    "ticket_id" BIGINT,
    "tag" VARCHAR,
    PRIMARY KEY ("ticket_id", "tag")
);
COMMENT ON TABLE support.ticket_tag IS 'Tags dos tickets (uma linha por tag)';
\copy support.ticket_tag FROM 'data/support_ticket_tag.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

COMMIT;

-- ============== Verificacao ==============

SELECT 'crm.users' AS tabela, COUNT(*) AS linhas FROM crm.users
UNION ALL SELECT 'crm.account' AS tabela, COUNT(*) AS linhas FROM crm.account
UNION ALL SELECT 'crm.product' AS tabela, COUNT(*) AS linhas FROM crm.product
UNION ALL SELECT 'crm.service_contract' AS tabela, COUNT(*) AS linhas FROM crm.service_contract
UNION ALL SELECT 'crm.contract_line_item' AS tabela, COUNT(*) AS linhas FROM crm.contract_line_item
UNION ALL SELECT 'erp_a.salesperson' AS tabela, COUNT(*) AS linhas FROM erp_a.salesperson
UNION ALL SELECT 'erp_a.customer' AS tabela, COUNT(*) AS linhas FROM erp_a.customer
UNION ALL SELECT 'erp_a.sales_order' AS tabela, COUNT(*) AS linhas FROM erp_a.sales_order
UNION ALL SELECT 'erp_a.sales_order_item' AS tabela, COUNT(*) AS linhas FROM erp_a.sales_order_item
UNION ALL SELECT 'erp_a.delivery' AS tabela, COUNT(*) AS linhas FROM erp_a.delivery
UNION ALL SELECT 'erp_a.invoice' AS tabela, COUNT(*) AS linhas FROM erp_a.invoice
UNION ALL SELECT 'erp_b.vendedor' AS tabela, COUNT(*) AS linhas FROM erp_b.vendedor
UNION ALL SELECT 'erp_b.cliente' AS tabela, COUNT(*) AS linhas FROM erp_b.cliente
UNION ALL SELECT 'erp_b.pedido' AS tabela, COUNT(*) AS linhas FROM erp_b.pedido
UNION ALL SELECT 'erp_b.item_pedido' AS tabela, COUNT(*) AS linhas FROM erp_b.item_pedido
UNION ALL SELECT 'fin.nota_fiscal' AS tabela, COUNT(*) AS linhas FROM fin.nota_fiscal
UNION ALL SELECT 'support.organization' AS tabela, COUNT(*) AS linhas FROM support.organization
UNION ALL SELECT 'support.users' AS tabela, COUNT(*) AS linhas FROM support.users
UNION ALL SELECT 'support.ticket' AS tabela, COUNT(*) AS linhas FROM support.ticket
UNION ALL SELECT 'support.ticket_tag' AS tabela, COUNT(*) AS linhas FROM support.ticket_tag
ORDER BY tabela;
