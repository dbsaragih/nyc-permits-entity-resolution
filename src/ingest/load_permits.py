"""Load DOB NOW: Build – Approved Permits into raw.permits (append-only snapshot)."""
import sys

import yaml

from src.db import get_connection
from src.ingest.log_helpers import finish_load, start_load
from src.ingest.socrata_client import fetch_all

COLUMNS = [
    "job_filing_number", "work_permit", "sequence_number", "filing_reason",
    "house_no", "street_name", "borough", "lot", "bin", "block", "c_b_no",
    "work_on_floor", "work_type", "permittee_s_license_type", "applicant_license",
    "applicant_first_name", "applicant_middle_name", "applicant_last_name",
    "applicant_business_name", "applicant_business_address",
    "filing_representative_first_name", "filing_representative_last_name",
    "filing_representative_business_name", "approved_date", "issued_date",
    "expired_date", "job_description", "estimated_job_costs",
    "owner_business_name", "owner_name", "permit_status", "tracking_number",
    "zip_code", "latitude", "longitude", "community_board", "council_district",
    "bbl", "census_tract", "nta",
]


def main() -> None:
    with open("config/settings.yaml") as f:
        cfg = yaml.safe_load(f)["sources"]["permits"]

    domain, dataset_id = cfg["domain"], cfg["dataset_id"]
    issued_from = cfg["issued_from"]
    where = "issued_date >= '" + issued_from + "'"

    conn = get_connection()
    load_id = start_load(conn, "permits", dataset_id)
    rows_fetched = rows_inserted = 0

    try:
        col_list = ", ".join(COLUMNS)
        with conn.cursor() as cur:
            with cur.copy(f"COPY raw.permits ({col_list}) FROM STDIN") as copy:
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