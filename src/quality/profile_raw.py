"""Stage 6: profile raw tables and print a Data Quality summary.

Covers completeness, duplicates, out-of-bounds coordinates, and placeholder
business names. Output feeds docs/03_data_quality_report.md.
"""
from src.db import get_connection

NYC_LAT_RANGE = (40.45, 40.95)
NYC_LON_RANGE = (-74.30, -73.65)

PLACEHOLDER_NAMES = [
    "", "N/A", "NA", "NONE", "OWNERS REP", "OWNER", "SAME AS ABOVE",
    "SELF", "UNKNOWN", ".", "-",
]


def section(title: str) -> None:
    print(f"\n{'=' * 70}\n{title}\n{'=' * 70}")


def run_query(cur, label: str, sql: str, params: tuple = ()) -> None:
    cur.execute(sql, params)
    rows = cur.fetchall()
    print(f"\n-- {label} --")
    for row in rows:
        print(row)


def main() -> None:
    conn = get_connection()
    with conn.cursor() as cur:

        section("1. ROW COUNTS")
        run_query(cur, "Row counts per raw table", """
            SELECT 'permits' AS tbl, count(*) FROM raw.permits
            UNION ALL SELECT 'registry', count(*) FROM raw.registry
            UNION ALL SELECT 'census_tracts', count(*) FROM raw.census_tracts
        """)

        section("2. COMPLETENESS - key columns, permits")
        run_query(cur, "Null/blank counts in permits key fields", """
            SELECT
                count(*) FILTER (WHERE owner_business_name IS NULL OR trim(owner_business_name) = '') AS owner_blank,
                count(*) FILTER (WHERE applicant_business_name IS NULL OR trim(applicant_business_name) = '') AS applicant_blank,
                count(*) FILTER (WHERE latitude IS NULL OR latitude = '') AS lat_blank,
                count(*) FILTER (WHERE longitude IS NULL OR longitude = '') AS lon_blank,
                count(*) FILTER (WHERE census_tract IS NULL OR census_tract = '') AS tract_blank,
                count(*) AS total
            FROM raw.permits
        """)

        section("3. COMPLETENESS - key columns, registry")
        run_query(cur, "Null/blank counts in registry key fields", """
            SELECT
                count(*) FILTER (WHERE current_entity_name IS NULL OR trim(current_entity_name) = '') AS name_blank,
                count(*) FILTER (WHERE dos_process_address_1 IS NULL OR trim(dos_process_address_1) = '') AS address_blank,
                count(*) FILTER (WHERE dos_process_zip IS NULL OR trim(dos_process_zip) = '') AS zip_blank,
                count(*) AS total
            FROM raw.registry
        """)

        section("4. DUPLICATES")
        run_query(cur, "Duplicate permit numbers (work_permit)", """
            SELECT work_permit, count(*) FROM raw.permits
            GROUP BY work_permit HAVING count(*) > 1
            ORDER BY count(*) DESC LIMIT 10
        """)
        run_query(cur, "Duplicate registry entities (dos_id)", """
            SELECT dos_id, count(*) FROM raw.registry
            GROUP BY dos_id HAVING count(*) > 1
            ORDER BY count(*) DESC LIMIT 10
        """)
        run_query(cur, "Duplicate census tracts (geoid)", """
            SELECT geoid, count(*) FROM raw.census_tracts
            GROUP BY geoid HAVING count(*) > 1
            ORDER BY count(*) DESC LIMIT 10
        """)

        section("5. OUT-OF-BOUNDS COORDINATES (permits)")
        run_query(cur, "Permits with non-numeric or out-of-NYC-range coordinates", """
            SELECT count(*) AS bad_coord_count
            FROM raw.permits
            WHERE latitude !~ '^-?[0-9.]+$'
               OR longitude !~ '^-?[0-9.]+$'
               OR latitude::float NOT BETWEEN %s AND %s
               OR longitude::float NOT BETWEEN %s AND %s
        """, (NYC_LAT_RANGE[0], NYC_LAT_RANGE[1], NYC_LON_RANGE[0], NYC_LON_RANGE[1]))

        section("6. PLACEHOLDER BUSINESS NAMES")
        placeholders_sql = ", ".join(["%s"] * len(PLACEHOLDER_NAMES))
        run_query(cur, "Placeholder owner_business_name values (count each)", f"""
            SELECT upper(trim(owner_business_name)) AS value, count(*)
            FROM raw.permits
            WHERE upper(trim(coalesce(owner_business_name, ''))) IN ({placeholders_sql})
            GROUP BY 1 ORDER BY count(*) DESC
        """, tuple(PLACEHOLDER_NAMES))
        run_query(cur, "Placeholder applicant_business_name values (count each)", f"""
            SELECT upper(trim(applicant_business_name)) AS value, count(*)
            FROM raw.permits
            WHERE upper(trim(coalesce(applicant_business_name, ''))) IN ({placeholders_sql})
            GROUP BY 1 ORDER BY count(*) DESC
        """, tuple(PLACEHOLDER_NAMES))

        section("7. ENTITY TYPE BREAKDOWN (registry)")
        run_query(cur, "Registry entity_type distribution", """
            SELECT entity_type, count(*) FROM raw.registry
            GROUP BY entity_type ORDER BY count(*) DESC LIMIT 15
        """)

        section("8. PERMIT STATUS / DATE RANGE SANITY CHECK")
        run_query(cur, "issued_date min/max and permit_status breakdown", """
            SELECT min(issued_date), max(issued_date) FROM raw.permits
        """)
        run_query(cur, "permit_status distribution", """
            SELECT permit_status, count(*) FROM raw.permits
            GROUP BY permit_status ORDER BY count(*) DESC
        """)

    conn.close()
    print("\nDone. Copy the output above into docs/03_data_quality_report.md.")


if __name__ == "__main__":
    main()