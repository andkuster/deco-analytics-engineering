"""
Extração e carga completa (full refresh): deco_prod -> deco_dw.raw.

Uso, a partir da raiz do repositório e com o venv ativo:
    python ingestion/extract_load.py
"""

import os
import time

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


def count_rows(conn: psycopg.Connection, table: sql.Identifier) -> int:
    """Conta as linhas de uma tabela."""
    return conn.execute(sql.SQL("SELECT count(*) FROM {}").format(table)).fetchone()[0]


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

    return count_rows(dst, target)


def main() -> None:
    load_dotenv()
    start = time.perf_counter()

    with connect(SOURCE_DB) as src, connect(TARGET_DB) as dst:
        # A origem só é lida, e sempre a partir da mesma "foto" dos dados.
        src.read_only = True
        src.isolation_level = psycopg.IsolationLevel.REPEATABLE_READ

        dst.execute("CREATE SCHEMA IF NOT EXISTS raw")

        tables = list_tables(src)
        if not tables:
            raise RuntimeError(f"Nenhuma tabela encontrada em {SOURCE_DB} nos schemas {SOURCE_SCHEMAS}")
        total = 0
        for schema, table in tables:
            columns = list_columns(src, schema, table)
            target = recreate_raw_table(dst, schema, table, columns)
            loaded = copy_table(src, dst, schema, table, columns, target)
            expected = count_rows(src, sql.Identifier(schema, table))
            if loaded != expected:
                raise RuntimeError(
                    f"{schema}.{table}: {expected} linhas na origem, {loaded} no raw"
                )
            source_name = f"{schema}.{table}"
            print(f"  {source_name:<28} -> raw.{schema}_{table}: {loaded:>6} linhas")
            total += loaded

    elapsed = time.perf_counter() - start
    print(f"\n{len(tables)} tabelas, {total} linhas carregadas em {elapsed:.1f}s")


if __name__ == "__main__":
    main()
