"""Load NYS Active Corporations registry into raw.registry, filtered to NYC counties."""
import sys

import yaml

from src.db import get_connection
from src.ingest.log_helpers import finish_load, start_load
from src.ingest.socrata_client import fetch_all

COLUMNS = [
    "dos_id", "current_entity_name", "initial_dos_filing_date", "county",
    "jurisdiction", "entity_type", "dos_process_name", "dos_process_address_1",
    "dos_process_city", "dos_process_state", "dos_process_zip",
]


def main() -> None:
    with open("config/settings.yaml") as f:
        cfg = yaml.safe_load(f)["sources"]["registry"]

    domain, dataset_id = cfg["domain"], cfg["dataset_id"]
    counties_quoted = ", ".join("'" + c + "'" for c in cfg["counties"])
    where = "county in (" + counties_quoted + ")"

    conn = get_connection()
    load_id = start_load(conn, "registry", dataset_id)
    rows_fetched = rows_inserted = 0

    try:
        col_list = ", ".join(COLUMNS)
        with conn.cursor() as cur:
            with cur.copy(f"COPY raw.registry ({col_list}) FROM STDIN") as copy:
                for page in fetch_all(domain, dataset_id, where=where):
                    rows_fetched += len(page)
                    for row in page:
                        copy.write_row(tuple(row.get(c) for c in COLUMNS))
                        rows_inserted += 1
                    print(f"  ... {rows_fetched} rows fetched so far", end="\r")
        conn.commit()
        print(f"\nDone. rows_fetched={rows_fetched} rows_inserted={rows_inserted}")
        finish_load(conn, load_id, rows_fetched, rows_inserted, "success")
    except Exception as exc:
        conn.rollback()
        finish_load(conn, load_id, rows_fetched, rows_inserted, "failed", str(exc))
        print(f"FAILED: {exc}", file=sys.stderr)
        raise
    finally:
        conn.close()


if __name__ == "__main__":
    main()