# Dicionário de dados

Tabelas dos sistemas de origem da DECO, como carregadas por `load-postgres.sql` no banco `deco_prod`. Os tipos são os do Postgres. Os nomes de colunas seguem o padrão de cada sistema de origem.

As descrições dizem o que cada campo **deveria** conter segundo o sistema de origem; o que ele realmente contém é parte da investigação (veja `desafios_de_dados.md`).

## `crm.users`

Usuários internos do CRM (comercial, CS, admin). Arquivo: `data/crm_user.csv`. Chave primária: `Id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `Id` | varchar | Identificador do usuário (padrão de ID do CRM) |
| `Name` | varchar | Nome do usuário |
| `Email` | varchar | E-mail corporativo |
| `ProfileName` | varchar | Perfil de acesso (Admin, Account Manager, CS Manager, Sales Rep) |
| `IsActive` | boolean | Usuário ativo |
| `CreatedDate` | timestamp | Data de criação do registro |
| `LastModifiedDate` | timestamp | Data da última alteração |

## `crm.account`

Clientes (lojas e redes de lojas) cadastrados pelo comercial. Arquivo: `data/crm_account.csv`. Chave primária: `Id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `Id` | varchar | Identificador da conta (cliente) |
| `Name` | varchar | Nome fantasia |
| `RazaoSocial__c` | varchar | Razão social |
| `CNPJ__c` | varchar | CNPJ do cliente |
| `Type` | varchar | Tipo de conta: Store (loja) ou Network (rede de lojas) |
| `ParentId` | varchar | Conta-mãe (rede à qual a loja pertence) |
| `Phone` | varchar | Telefone |
| `BillingCity` | varchar | Cidade de faturamento |
| `BillingState` | varchar | UF de faturamento |
| `SalesModality__c` | varchar | Modalidade de venda (Consultivo, Digital, Indireto) |
| `Segment__c` | varchar | Segmento do cliente (Básico, Standard, Premium) |
| `OwnerId` | varchar | Usuário do CRM responsável pela conta |
| `IsDeleted` | boolean | Registro excluído logicamente |
| `CreatedDate` | timestamp | Data de criação |
| `LastModifiedDate` | timestamp | Data da última alteração |

## `crm.product`

Catálogo de produtos das marcas DECO. Arquivo: `data/crm_product.csv`. Chave primária: `Id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `Id` | varchar | Identificador do produto no CRM |
| `ProductCode` | varchar | Código do produto (SKU) |
| `Name` | varchar | Nome do produto (marca - categoria - linha) |
| `Brand__c` | varchar | Marca própria DECO |
| `MaterialType__c` | varchar | Categoria (Acabamento, Decoração, Kit Reforma) |
| `IsActive` | boolean | Produto ativo no catálogo |
| `CreatedDate` | timestamp | Data de criação |

## `crm.service_contract`

Contratos de fornecimento firmados com clientes. Arquivo: `data/crm_service_contract.csv`. Chave primária: `Id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `Id` | bigint | Identificador do contrato |
| `ContractNumber` | varchar | Número do contrato |
| `Name` | varchar | Nome do contrato |
| `AccountId` | varchar | Cliente (crm.account) |
| `OwnerId` | varchar | Usuário responsável (crm.users) |
| `Status` | varchar | Situação (Draft, Activated, Expired, Cancelled) |
| `StartDate` | date | Início de vigência |
| `EndDate` | date | Fim de vigência |
| `Brand__c` | varchar | Marca principal do contrato |
| `GrandTotal` | numeric(14,2) | Valor total com desconto |
| `TotalPrice` | numeric(14,2) | Valor total bruto |
| `Discount` | numeric(8,4) | Percentual de desconto (0 a 1) |
| `MarketingModel__c` | varchar | Modelo comercial (Direto, Parceiro, Franquia) |
| `IsDeleted` | boolean | Registro excluído logicamente |
| `CreatedDate` | timestamp | Data de criação |
| `LastModifiedDate` | timestamp | Data da última alteração |

## `crm.contract_line_item`

Itens (produtos) de cada contrato. Arquivo: `data/crm_contract_line_item.csv`. Chave primária: `Id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `Id` | varchar | Identificador do item |
| `ServiceContractId` | bigint | Contrato (crm.service_contract) |
| `ProductId` | varchar | Produto (crm.product) |
| `MaterialType__c` | varchar | Categoria do item |
| `ProductLine__c` | varchar | Linha de produto (Pisos, Tintas, Iluminação...) |
| `Segment__c` | varchar | Segmento |
| `Quantity` | bigint | Quantidade contratada |
| `UnitPrice` | numeric(14,2) | Preço unitário |
| `Discount` | numeric(8,4) | Percentual de desconto (0 a 1) |
| `TotalPrice` | numeric(14,2) | Valor total do item |
| `CreatedDate` | timestamp | Data de criação |

## `erp_a.salesperson`

Vendedores do ERP A. Arquivo: `data/erp_a_salesperson.csv`. Chave primária: `SlpCode`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `SlpCode` | bigint | Código do vendedor |
| `SlpName` | varchar | Nome do vendedor |
| `Memo` | varchar | Observação (região de atuação) |
| `Active` | varchar | Ativo (Y/N) |

## `erp_a.customer`

Cadastro de clientes do ERP A. Arquivo: `data/erp_a_customer.csv`. Chave primária: `CardCode`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `CardCode` | varchar | Código do cliente no ERP A |
| `CardName` | varchar | Nome do cliente |
| `CNPJ` | varchar | CNPJ do cliente |
| `City` | varchar | Cidade |
| `State` | varchar | UF |
| `Phone1` | varchar | Telefone |
| `E_Mail` | varchar | E-mail |
| `SlpCode` | bigint | Vendedor responsável (erp_a.salesperson) |
| `CreateDate` | date | Data de criação |
| `UpdateDate` | date | Data da última alteração |

## `erp_a.sales_order`

Pedidos de venda do ERP A (cabeçalho). Arquivo: `data/erp_a_sales_order.csv`. Chave primária: `DocEntry`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `DocEntry` | bigint | Identificador interno do pedido |
| `DocNum` | bigint | Número do pedido |
| `CardCode` | varchar | Cliente (erp_a.customer) |
| `NumAtCard` | varchar | Referência do cliente: número do contrato |
| `DocDate` | date | Data do pedido |
| `DocDueDate` | date | Data prevista de entrega |
| `DocStatus` | varchar | Status do documento (O = aberto, C = fechado) |
| `Cancelled` | varchar | Pedido cancelado (Y/N) |
| `Comments` | varchar | Observações |
| `SlpCode` | bigint | Vendedor (erp_a.salesperson) |
| `CreateDate` | date | Data de criação |
| `UpdateDate` | date | Data da última alteração |

## `erp_a.sales_order_item`

Itens dos pedidos de venda do ERP A. Arquivo: `data/erp_a_sales_order_item.csv`. Chave primária: `DocEntry`, `LineNum`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `DocEntry` | bigint | Pedido (erp_a.sales_order) |
| `LineNum` | bigint | Número da linha no pedido |
| `ItemCode` | varchar | Código do produto (SKU) |
| `ItemName` | varchar | Descrição do produto |
| `Quantity` | bigint | Quantidade pedida |
| `DelivrdQty` | bigint | Quantidade entregue |
| `OpenQty` | bigint | Quantidade em aberto |
| `ShipDate` | date | Data prevista de envio |
| `LineStatus` | varchar | Status da linha (O = aberta, C = fechada) |
| `Price` | numeric(14,2) | Preço unitário |
| `LineTotal` | numeric(14,2) | Valor total da linha |

## `erp_a.delivery`

Entregas do ERP A. Arquivo: `data/erp_a_delivery.csv`. Chave primária: `DocEntry`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `DocEntry` | bigint | Identificador interno da entrega |
| `DocNum` | bigint | Número da entrega |
| `CardCode` | varchar | Cliente (erp_a.customer) |
| `BaseEntry` | bigint | Documento de origem (pedido) |
| `DocDate` | date | Data da entrega |
| `DocStatus` | varchar | Status do documento (O/C) |
| `Cancelled` | varchar | Entrega cancelada (Y/N) |
| `CreateDate` | date | Data de criação |

## `erp_a.invoice`

Notas fiscais do ERP A. Arquivo: `data/erp_a_invoice.csv`. Chave primária: `DocEntry`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `DocEntry` | bigint | Identificador interno da nota |
| `DocNum` | bigint | Número da nota |
| `CardCode` | varchar | Cliente (erp_a.customer) |
| `BaseEntry` | bigint | Documento de origem (pedido) |
| `DocDate` | date | Data de emissão |
| `DocTotal` | numeric(14,2) | Valor total da nota |
| `VatSum` | numeric(14,2) | Valor de impostos |
| `Cancelled` | varchar | Nota cancelada (Y/N) |
| `CreateDate` | date | Data de criação |

## `erp_b.vendedor`

Vendedores do ERP B (legado). Arquivo: `data/erp_b_vendedor.csv`. Chave primária: `id_vendedor`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id_vendedor` | bigint | Código do vendedor |
| `nome` | varchar | Nome do vendedor |
| `email` | varchar | E-mail |
| `regiao` | varchar | Região de atuação |
| `ativo` | varchar | Ativo (S/N) |

## `erp_b.cliente`

Cadastro de clientes do ERP B (legado). Arquivo: `data/erp_b_cliente.csv`. Chave primária: `id_cliente`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id_cliente` | bigint | Código do cliente no ERP B |
| `nome_cliente` | varchar | Nome do cliente |
| `cnpj` | varchar | CNPJ do cliente |
| `cidade` | varchar | Cidade |
| `estado` | varchar | UF |
| `email` | varchar | E-mail |
| `id_vendedor` | bigint | Vendedor responsável (erp_b.vendedor) |
| `dt_cadastro` | date | Data de cadastro |
| `dt_atualizacao` | date | Data da última alteração |

## `erp_b.pedido`

Pedidos do ERP B (legado). Arquivo: `data/erp_b_pedido.csv`. Chave primária: `id_pedido`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id_pedido` | bigint | Código do pedido |
| `id_cliente` | bigint | Cliente (erp_b.cliente) |
| `num_contrato` | varchar | Número do contrato |
| `dt_pedido` | date | Data do pedido |
| `dt_entrega_prevista` | date | Data prevista de entrega |
| `status` | varchar | Status do pedido |
| `id_vendedor` | bigint | Vendedor (erp_b.vendedor) |
| `dt_criacao` | timestamp | Data de criação |
| `dt_atualizacao` | timestamp | Data da última alteração |

## `erp_b.item_pedido`

Itens dos pedidos do ERP B. Arquivo: `data/erp_b_item_pedido.csv`. Chave primária: `id_item`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id_item` | bigint | Código do item |
| `id_pedido` | bigint | Pedido (erp_b.pedido) |
| `cod_produto` | varchar | Código do produto (SKU) |
| `desc_produto` | varchar | Descrição do produto |
| `qtd_pedida` | bigint | Quantidade pedida |
| `preco_unitario` | numeric(14,2) | Preço unitário |
| `dt_criacao` | timestamp | Data de criação |

## `fin.nota_fiscal`

Notas fiscais e status de entrega dos pedidos do ERP B. Arquivo: `data/fin_nota_fiscal.csv`. Chave primária: `id_nf`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id_nf` | bigint | Identificador da nota fiscal |
| `numero_nf` | varchar | Número da nota |
| `serie_nf` | bigint | Série da nota |
| `id_pedido_erp_b` | bigint | Pedido de origem (erp_b.pedido) |
| `cnpj_cliente` | varchar | CNPJ do cliente |
| `nome_cliente` | varchar | Nome do cliente |
| `dt_emissao` | date | Data de emissão |
| `valor_total` | numeric(14,2) | Valor total da nota |
| `valor_impostos` | numeric(14,2) | Valor de impostos |
| `cnpj_transportadora` | varchar | CNPJ da transportadora |
| `nome_transportadora` | varchar | Nome da transportadora |
| `codigo_rastreio` | varchar | Código de rastreio |
| `dt_prevista_entrega` | date | Data prevista de entrega |
| `dt_entrega_real` | date | Data efetiva da entrega |
| `status_entrega` | varchar | Status logístico da entrega |
| `qtd_entregue` | bigint | Quantidade entregue |
| `dt_criacao` | timestamp | Data de criação |

## `support.organization`

Organizações (clientes) no sistema de atendimento. Arquivo: `data/support_organization.csv`. Chave primária: `id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id` | bigint | Identificador da organização |
| `name` | varchar | Nome da organização (cliente) |
| `details` | varchar | Observações livres |
| `external_id` | varchar | Identificador externo |
| `domain_names` | varchar | Domínio de e-mail da organização |
| `created_at` | timestamp | Data de criação |
| `updated_at` | timestamp | Data da última alteração |

## `support.users`

Usuários do atendimento (agentes e solicitantes). Arquivo: `data/support_user.csv`. Chave primária: `id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id` | bigint | Identificador do usuário |
| `name` | varchar | Nome |
| `email` | varchar | E-mail |
| `phone` | varchar | Telefone |
| `organization_id` | bigint | Organização (support.organization) |
| `role` | varchar | Papel: agent (atendente DECO) ou end-user (cliente) |
| `is_active` | boolean | Usuário ativo |
| `created_at` | timestamp | Data de criação |
| `updated_at` | timestamp | Data da última alteração |

## `support.ticket`

Tickets de suporte pós-venda. Arquivo: `data/support_ticket.csv`. Chave primária: `id`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `id` | bigint | Identificador do ticket |
| `subject` | varchar | Assunto |
| `description` | varchar | Descrição |
| `status` | varchar | Status (new, open, pending, solved, closed) |
| `priority` | varchar | Prioridade (low, normal, high, urgent) |
| `type` | varchar | Tipo (question, incident, problem, task) |
| `requester_id` | bigint | Solicitante (support.users) |
| `submitter_id` | bigint | Quem registrou (support.users) |
| `assignee_id` | bigint | Atendente responsável (support.users) |
| `organization_id` | bigint | Organização (support.organization) |
| `tags` | varchar | Tags do ticket (texto separado por espaço) |
| `custom_field_order_ref` | bigint | Campo customizado: referência do pedido |
| `custom_field_cnpj` | varchar | Campo customizado: CNPJ informado |
| `satisfaction_score` | varchar | Avaliação de satisfação (good/bad) |
| `satisfaction_comment` | varchar | Comentário da avaliação |
| `created_at` | timestamp | Abertura do ticket |
| `updated_at` | timestamp | Última atualização |
| `solved_at` | timestamp | Data de resolução |
| `due_at` | timestamp | Prazo (SLA) |

## `support.ticket_tag`

Tags dos tickets (uma linha por tag). Arquivo: `data/support_ticket_tag.csv`. Chave primária: `ticket_id`, `tag`.

| Coluna | Tipo | Descrição |
|---|---|---|
| `ticket_id` | bigint | Ticket (support.ticket) |
| `tag` | varchar | Tag |
