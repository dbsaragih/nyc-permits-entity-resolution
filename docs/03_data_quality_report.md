# 03 – Data Quality Report (Baseline)

Profiling run: `src/quality/profile_raw.py`, executed 2026-12-29.

## 1. Row counts (raw layer)

| Source | Rows |
|---|---|
| permits | 341,278 |
| registry | 2,114,939 |
| census_tracts | 2,325 |

## 2. Completeness

| Table | Field | Blank/null | % of total |
|---|---|---|---|
| permits | owner_business_name | 13,021 | 3.8% |
| permits | applicant_business_name | 35 | 0.01% |
| permits | latitude / longitude / census_tract | 1,419 each | 0.4% |
| registry | current_entity_name | 0 | 0% |
| registry | dos_process_address_1 | 36,088 | 1.7% |
| registry | dos_process_zip | 41,734 | 2.0% |

Applicant (contractor) business name is essentially complete, supporting it as
the primary matching target; owner business name has more gaps.

## 3. Duplicate records — source-system characteristic, not an ingestion bug

**Finding:** 51,032 of 341,278 permit rows (15.0%) are duplicates on
`(work_permit, sequence_number)` — i.e. the same permit version repeated.

**Root-cause investigation:** queried the DOB NOW Socrata API directly for one
affected permit (`Q01104726-I1-GC-CX`). The API itself returned 35 rows, each
with a distinct internal `:id`, but collapsing to only 7 distinct
`sequence_number` values (5 copies of each). This rules out a pagination or
ingestion bug on our side — the source system itself emits repeated records
for the same permit version.

**Handling:** raw.permits is kept as an unmodified snapshot (standard ELT
practice). Deduplication to one row per `(work_permit, sequence_number)` is
applied in the staging layer (Stage 7), keeping the earliest `raw_id` per
group.

Registry shows a similar but much smaller pattern (2 duplicate `dos_id`
pairs out of 2,114,939), handled the same way in staging.

Census tracts: 0 duplicates on `geoid`.

## 4. Coordinate validity

No permits have non-numeric or out-of-NYC-range coordinates among rows that
have coordinates. Note: 1,419 rows have no coordinates at all (see Section 2),
which this check does not flag as "invalid" — it simply excludes them, since
NULL comparisons do not evaluate to true/false in SQL. Those rows will be
excluded from spatial analysis (Stage 10) and noted there.

## 5. Placeholder business names (permits)

| Field | Value | Count |
|---|---|---|
| owner_business_name | (blank/null) | 13,021 |
| owner_business_name | N/A | 7,013 |
| owner_business_name | OWNERS REP | 2,152 |
| owner_business_name | NA | 638 |
| owner_business_name | SELF | 410 |
| owner_business_name | NONE | 177 |
| owner_business_name | OWNER | 50 |
| owner_business_name | - / . | 14 |
| **Total owner placeholders** | | **23,475 (6.9%)** |
| applicant_business_name | (blank/null + N/A + NONE + OWNER) | 41 (0.01%) |

Owner business name has a meaningful placeholder rate; this is one reason the
matching target set (Stage 9) includes `applicant_business_name`
(contractor), which is far cleaner, rather than relying on owner name alone.

## 6. Registry entity type distribution

Dominated by Domestic LLC (892,306) and Domestic Business Corporation
(799,982) — together 84% of all registry entities across the 5 NYC counties.
Full breakdown in the profiling script output.

## 7. Date range and status sanity check

- `issued_date` range: 2025-01-01 to 2026-12-24 — consistent with the
  configured `issued_from` scope.
- `permit_status`: 206,462 "Permit Issued" + 134,816 "Signed-off" =
  341,278 — accounts for 100% of rows, no unexpected status values.

## Summary of decisions carried into Stage 7

1. Deduplicate permits and registry on their natural keys, keeping the
   earliest `raw_id` per group.
2. Drop rows with placeholder/blank business names before matching on that
   field (apply separately per target: owner vs. applicant).
3. Exclude rows with missing coordinates from spatial analysis; keep them in
   the entity-resolution step (matching does not require coordinates).

## 8. Stage 7 normalization — outcomes

- `staging.permits`: 290,248 rows (one per `work_permit` + `sequence_number`,
  including 2 rows where `sequence_number` was blank in the source and was
  coalesced to `0`).
- `staging.permits_latest` (view): 227,706 rows — one per `work_permit`,
  keeping only the latest `sequence_number`. This view, not `staging.permits`,
  is the input for Stage 8 (matching) and Stage 10 (spatial analysis).
- `staging.registry`: 2,114,937 rows (2,114,939 minus 2 duplicate `dos_id`).
- Business-name normalization verified on sample rows: punctuation stripped
  correctly (e.g. "KINGS VILLAGE CORP." -> "KINGS VILLAGE CORP").