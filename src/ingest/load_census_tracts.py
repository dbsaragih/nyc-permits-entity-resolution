"""Load 2020 Census Tracts into raw.census_tracts, geometry loaded directly from GeoJSON."""
import json
import sys

import yaml

from src.db import get_connection
from src.ingest.log_helpers import finish_load, start_load
from src.ingest.socrata_client import fetch_all

ATTR_COLUMNS = [
    "ctlabel", "borocode", "boroname", "ct2020", "boroct2020", "cdeligibil",
    "ntaname", "nta2020", "cdta2020", "cdtaname", "geoid", "shape_leng", "shape_area",
]


def main() -> None:
    with open("config/settings.yaml") as f:
        cfg = yaml.safe_load(f)["sources"]["census_tracts"]

    domain, dataset_id = cfg["domain"], cfg["dataset_id"]
    col_list = ", ".join(ATTR_COLUMNS + ["geom"])
    placeholders = ", ".join(["%s"] * len(ATTR_COLUMNS)) + ", ST_SetSRID(ST_GeomFromGeoJSON(%s), 4326)"

    conn = get_connection()
    load_id = start_load(conn, "census_tracts", dataset_id)
    rows_fetched = rows_inserted = 0

    try:
        with conn.cursor() as cur:
            for page in fetch_all(domain, dataset_id, page_size=500):
                rows_fetched += len(page)
                for row in page:
                    values = [row.get(c) for c in ATTR_COLUMNS]
                    values.append(json.dumps(row["the_geom"]))
                    cur.execute(
                        f"INSERT INTO raw.census_tracts ({col_list}) VALUES ({placeholders})",
                        values,
                    )
                    rows_inserted += 1
        conn.commit()
        print(f"Done. rows_fetched={rows_fetched} rows_inserted={rows_inserted}")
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