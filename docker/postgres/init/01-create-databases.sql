-- Executado pela imagem oficial do Postgres apenas na PRIMEIRA subida
-- (quando o volume de dados está vazio).

-- Simula o banco de produção da empresa (sistemas de origem)
CREATE DATABASE deco_prod;

-- Data warehouse (camadas raw, staging, intermediate e marts)
CREATE DATABASE deco_dw;