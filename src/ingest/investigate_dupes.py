"""One-off investigation: query the Socrata API directly for one permit number
to see whether the SOURCE returns duplicate rows, and whether their :id differs."""
import requests

url = "https://data.cityofnewyork.us/resource/rbx6-tga4.json"
params = {
    "$where": "work_permit = 'Q01104726-I1-GC-CX'",
    "$select": "*, :id",
    "$limit": 200,
}
resp = requests.get(url, params=params, timeout=60)
rows = resp.json()
print(f"Total rows returned by API for this work_permit: {len(rows)}")
print()
for r in rows:
    print(r.get(":id"), "|", r.get("sequence_number"), "|", r.get("filing_reason"), "|", r.get("issued_date"))