"""Helpers for recording ingestion runs in raw.load_log."""
import psycopg


def start_load(conn: psycopg.Connection, source_name: str, dataset_id: str) -> int:
    with conn.cursor() as cur:
        cur.execute(
            """
            INSERT INTO raw.load_log (source_name, dataset_id, status)
            VALUES (%s, %s, 'running')
            RETURNING load_id
            """,
            (source_name, dataset_id),
        )
        load_id = cur.fetchone()[0]
    conn.commit()
    return load_id


def finish_load(
    conn: psycopg.Connection,
    load_id: int,
    rows_fetched: int,
    rows_inserted: int,
    status: str,
    error_message: str | None = None,
) -> None:
    with conn.cursor() as cur:
        cur.execute(
            """
            UPDATE raw.load_log
            SET finished_at = now(), rows_fetched = %s, rows_inserted = %s,
                status = %s, error_message = %s
            WHERE load_id = %s
            """,
            (rows_fetched, rows_inserted, status, error_message, load_id),
        )
    conn.commit()