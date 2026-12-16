"""
Extração e carga completa (full refresh): deco_prod -> deco_dw.raw.

Uso, a partir da raiz do repositório e com o venv ativo:
    python ingestion/extract_load.py
"""

import os

import psycopg
from dotenv import load_dotenv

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


def main() -> None:
    load_dotenv()

    with connect(SOURCE_DB) as src:
        tables = list_tables(src)

    with connect(TARGET_DB):
        print(f"Conexão com {TARGET_DB}: ok")

    print(f"{len(tables)} tabelas encontradas em {SOURCE_DB}:")
    for schema, table in tables:
        print(f"  {schema}.{table}")


if __name__ == "__main__":
    main()
