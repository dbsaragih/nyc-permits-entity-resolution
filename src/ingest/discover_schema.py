"""Fetch a few sample rows from each source and print their field names.

Run this once before writing the raw table DDL, so column names match the
real Socrata field names exactly (not guessed from the portal's display labels).
"""
import json

from src.ingest.socrata_client import fetch_all

SOURCES = {
    "permits":       ("data.cityofnewyork.us", "rbx6-tga4"),
    "registry":      ("data.ny.gov",           "n9v6-gdp6"),
    "census_tracts": ("data.cityofnewyork.us", "63ge-mke6"),
}


def main() -> None:
    for name, (domain, dataset_id) in SOURCES.items():
        print(f"\n=== {name} ({domain}/{dataset_id}) ===")
        try:
            page = next(fetch_all(domain, dataset_id, page_size=3))
        except StopIteration:
            print("  (no rows returned)")
            continue
        print(f"  sample row count: {len(page)}")
        print(f"  field names ({len(page[0])}):")
        for key in page[0]:
            print(f"    - {key}")
        print("  first row (truncated):")
        print(json.dumps(page[0], indent=2)[:1500])


if __name__ == "__main__":
    main()