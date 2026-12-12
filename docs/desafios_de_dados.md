# Desafios de dados

Os dados da DECO vêm de cinco sistemas que nasceram separados e nunca foram integrados. Este documento lista os **tipos** de problema que a camada analítica precisa enfrentar, sem dizer onde estão nem como resolvê-los: encontrá-los, medi-los e decidir o tratamento faz parte do projeto.

Uma boa prática é registrar cada achado e a decisão tomada (em `docs/` ou na documentação do dbt), junto com um teste que garanta que o problema continua tratado.

## 1. Identidade do cliente

O mesmo cliente pode estar cadastrado no CRM, nos dois ERPs e no sistema de atendimento, cada um com seu próprio código, nome e formato de documento.

- Qual atributo permite reconhecer que dois registros são o mesmo cliente?
- Esse atributo está sempre preenchido, no mesmo formato e no mesmo campo?
- O que fazer com clientes que existem em um sistema e não em outro?

## 2. Chaves de relacionamento

Nem toda coluna com cara de chave liga as tabelas que parece ligar.

- Qual coluna de fato referencia o documento de origem?
- Um join que "funciona" (retorna linhas) está retornando as linhas certas?
- Uma referência que pode apontar para mais de um sistema: como saber para qual?

## 3. Formatos de identificadores

Identificadores digitados ou integrados por processos diferentes tendem a variar em caixa, espaços, pontuação e máscara.

- Quantas grafias diferentes existem para o mesmo tipo de identificador?
- A normalização recupera relacionamentos que pareciam perdidos?

## 4. Vocabulários de status

Cada sistema descreve o andamento de um pedido, uma entrega ou um ticket do seu jeito, às vezes com mais de uma convenção no mesmo campo.

- Quais estados de negócio existem de verdade?
- Como mapear cada valor de origem para um estado padronizado, de forma rastreável?

## 5. Fontes que se contradizem

Quando dois sistemas falam sobre o mesmo fato (o status de um pedido, por exemplo), eles nem sempre concordam.

- Qual fonte é a "verdade" para cada informação?
- Como tornar a divergência visível em vez de escondê-la?

## 6. Valores e quantidades

Totais calculados de formas diferentes (itens, documentos, contratos) e quantidades parciais (pedida, entregue, em aberto) precisam fechar entre si.

- Os totais batem entre os níveis de detalhe?
- As quantidades são coerentes dentro da mesma linha?

## 7. Datas e sequência de eventos

O ciclo tem uma ordem natural: contrato, pedido, faturamento, entrega, atendimento.

- Os eventos respeitam essa ordem?
- Existem datas fora do período esperado ou impossíveis?

## 8. Cadastros incompletos e completude do ciclo

Nem todo pedido tem contrato, nem toda venda tem entrega ou nota, nem todo ticket tem pedido associado.

- Quais lacunas são esperadas pelo negócio e quais são falhas de registro?
- Como representar etapas ausentes nas tabelas de fatos?

## 9. Registros que não deveriam ser analisados

Bases operacionais acumulam registros de teste, homologação, inativos ou excluídos logicamente.

- Como identificá-los?
- Eles devem ser removidos, sinalizados ou mantidos?

## 10. Catálogos e descrições divergentes

O mesmo produto pode ter descrições diferentes em cada sistema, e pode haver códigos que não existem no catálogo oficial.

- Qual sistema é a fonte do catálogo?
- O que fazer com produtos vendidos que não estão no catálogo?

## 11. Informação duplicada em formatos diferentes

Às vezes a mesma informação aparece em mais de um lugar: em uma coluna de texto livre e em uma tabela estruturada, por exemplo.

- As duas representações são consistentes?
- Qual delas o modelo deve usar?

## 12. Nomes e mudanças de cadastro

Nomes de clientes e pessoas não são identificadores confiáveis: há homônimos, variações e registros desatualizados.

- Quando um nome pode (ou não) ser usado como critério de ligação?
- Como lidar com alterações de cadastro ao longo do tempo?
