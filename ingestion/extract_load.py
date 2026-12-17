"""
Extração e carga completa (full refresh): deco_prod -> deco_dw.raw.

Uso, a partir da raiz do repositório e com o venv ativo:
    python ingestion/extract_load.py
"""

import os

import psycopg
from dotenv import load_dotenv
from psycopg import sql

SOURCE_DB = "deco_prod"
TARGET_DB = "deco_dw"
SOURCE_SCHEMAS = ["crm", "erp_a", "erp_b", "fin", "support"]


def connect(dbname: str) -> psycopg.Connection:
    """Abre uma conexão com um banco do Postgres do projeto."""
    return psycopg.connect(
        host=os.getenv("POSTGRES_HOST", "localhost"),
        port=os.getenv("POSTGRES_PORT", "5433"),
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        dbname=dbname,
    )


def list_tables(conn: psycopg.Connection) -> list[tuple[str, str]]:
    """Lista as tabelas dos schemas de origem, em ordem alfabética."""
    query = """
        SELECT table_schema, table_name
        FROM information_schema.tables
        WHERE table_schema = ANY(%s)
          AND table_type = 'BASE TABLE'
        ORDER BY table_schema, table_name
    """
    return conn.execute(query, (SOURCE_SCHEMAS,)).fetchall()


def list_columns(conn: psycopg.Connection, schema: str, table: str) -> list[tuple[str, str]]:
    """Lista as colunas de uma tabela com o tipo exato, na ordem da origem."""
    query = """
        SELECT a.attname, format_type(a.atttypid, a.atttypmod)
        FROM pg_catalog.pg_attribute AS a
        WHERE a.attrelid = %s::regclass
          AND a.attnum > 0
          AND NOT a.attisdropped
        ORDER BY a.attnum
    """
    qualified_name = sql.Identifier(schema, table).as_string(conn)
    return conn.execute(query, (qualified_name,)).fetchall()


def recreate_raw_table(
    dst: psycopg.Connection, schema: str, table: str, columns: list[tuple[str, str]]
) -> sql.Identifier:
    """Apaga e recria a tabela no raw com as colunas da origem e os metadados de carga."""
    target = sql.Identifier("raw", f"{schema}_{table}")
    column_defs = [
        sql.SQL("{} {}").format(sql.Identifier(name), sql.SQL(data_type))
        for name, data_type in columns
    ]
    column_defs += [
        sql.SQL("_loaded_at timestamptz NOT NULL DEFAULT now()"),
        sql.SQL("_source text NOT NULL DEFAULT {}").format(sql.Literal(f"{schema}.{table}")),
    ]
    dst.execute(sql.SQL("DROP TABLE IF EXISTS {}").format(target))
    dst.execute(sql.SQL("CREATE TABLE {} ({})").format(target, sql.SQL(", ").join(column_defs)))
    return target


def copy_table(
    src: psycopg.Connection,
    dst: psycopg.Connection,
    schema: str,
    table: str,
    columns: list[tuple[str, str]],
    target: sql.Identifier,
) -> int:
    """Copia os dados da origem para o raw via COPY e devolve o total de linhas no destino."""
    column_list = sql.SQL(", ").join(sql.Identifier(name) for name, _ in columns)
    copy_out = sql.SQL("COPY {} ({}) TO STDOUT").format(sql.Identifier(schema, table), column_list)
    copy_in = sql.SQL("COPY {} ({}) FROM STDIN").format(target, column_list)

    with src.cursor() as src_cur, dst.cursor() as dst_cur:
        with src_cur.copy(copy_out) as reader, dst_cur.copy(copy_in) as writer:
            for chunk in reader:
                writer.write(chunk)

    return dst.execute(sql.SQL("SELECT count(*) FROM {}").format(target)).fetchone()[0]


def main() -> None:
    load_dotenv()

    with connect(SOURCE_DB) as src, connect(TARGET_DB) as dst:
        dst.execute("CREATE SCHEMA IF NOT EXISTS raw")

        # Etapa 3: uma tabela só. Na etapa 4 vira um loop pelas 20.
        schema, table = "crm", "account"
        columns = list_columns(src, schema, table)
        target = recreate_raw_table(dst, schema, table, columns)
        rows = copy_table(src, dst, schema, table, columns, target)
        print(f"{schema}.{table} -> raw.{schema}_{table}: {rows} linhas")


if __name__ == "__main__":
    main()
