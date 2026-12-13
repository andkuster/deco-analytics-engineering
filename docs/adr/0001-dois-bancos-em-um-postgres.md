# ADR-001: Dois bancos (`deco_prod` e `deco_dw`) em um único Postgres

- **Status:** Aceito
- **Data:** 2026-12-13
- **Ticket:** DECO-004

## Contexto

O projeto precisa simular dois ambientes da DECO: os **sistemas de origem** (CRM, ERPs, financeiro, atendimento), que numa empresa real ficam em produção, e o **data warehouse**, onde os dados são tratados para análise.

É um ambiente local, de estudo e portfólio, rodando em uma única máquina. Já existe um Postgres instalado na porta 5432, com outros projetos, que não deve ser afetado. Qualquer pessoa que clonar o repositório precisa conseguir subir o mesmo ambiente.

A pergunta é: como separar origem e DW de forma realista sem pesar no ambiente local?

## Decisão

Um único container Postgres 17, exposto na porta **5433**, com dois **bancos**:

- `deco_prod`: sistemas de origem (schemas `crm`, `erp_a`, `erp_b`, `fin`, `support`);
- `deco_dw`: data warehouse (schemas `raw`, `staging`, `intermediate`, `marts`).

Os bancos são criados por um script em `docker/postgres/init/` na primeira
subida do container.

## Alternativas consideradas

1. **Um banco só, com schemas separados.** Mais simples, mas o Postgres permite consultar entre schemas do mesmo banco: o dbt leria a origem diretamente e não haveria etapa de extração e carga. Isso não representaria uma grande empresa, onde o DW não acessa os bancos de produção, e eliminaria justamente a parte do projeto que exercita a ingestão.
<br>
2. **Dois containers (um para a origem, outro para o DW).** É o cenário mais realista, mas dobra o consumo de memória e a configuração (duas portas, dois volumes, duas credenciais) sem ganho de aprendizado para este projeto.
<br>
3. **Usar o Postgres local (5432).** Misturaria este projeto com dados de outros estudos e não seria reproduzível: depende de como cada máquina está configurada, enquanto o container é definido no repositório.

## Consequências

**Positivas**
- O Postgres não consulta entre bancos, então a separação entre origem e DW é real: os dados só chegam ao `deco_dw` por meio de um pipeline de extração e carga, que será orquestrado pelo Airflow.
- Ambiente reproduzível: `docker compose up -d` sobe tudo igual em qualquer máquina.
- Baixo custo de recursos: um único servidor Postgres.

**Negativas**
- Mais complexidade: é preciso construir e manter o pipeline de EL.
- Os dados de origem ficam duplicados (`deco_prod` e `deco_dw.raw`).
- O isolamento é lógico, não físico: os dois bancos dividem CPU, memória e disco, e uma carga pesada no DW afetaria a "produção".
- O mesmo superusuário acessa os dois bancos; não há separação de permissões (aceitável num ambiente local, a rever se o projeto evoluir).