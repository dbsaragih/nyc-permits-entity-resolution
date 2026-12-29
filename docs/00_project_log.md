# 00 – Project Log

Running record of how this project was scoped, planned and built. Newest entries are added at the bottom of Section 5.

---

## 1. Purpose

Link New York City building permits to the official New York State company registry using **fuzzy matching / entity resolution** (Python `rapidfuzz`, PostgreSQL `pg_trgm`), and analyse construction activity by census tract with **PostGIS** spatial joins.

The project demonstrates a reproducible ETL pattern used in data engineering work: joining public datasets to produce lead-scoring outputs.

---

## 2. Data sources

| # | Dataset | Publisher / portal ID | Role |
|---|---|---|---|
| A | DOB NOW: Build – Approved Permits | NYC Department of Buildings, NYC Open Data, `rbx6-tga4` | Left side of the match: owner and contractor business names, addresses, coordinates |
| B | Active Corporations: Beginning 1800 | NYS Department of State, data.ny.gov, `n9v6-gdp6` | Right side of the match: official company registry |
| C | 2020 Census Tracts (clipped to shoreline) | NYC Department of City Planning, NYC Open Data, `63ge-mke6` | Polygons for point-in-polygon analysis |

**Why New York:** city permits and the state registry are both open, free, and served through the same Socrata API, so a single ingestion pattern covers both.

**Known limitation:** dataset B contains *active* entities only. Permit parties that have since dissolved cannot be matched.

---

## 3. Key design decisions

| Area | Decision |
|---|---|
| Scope | Permits issued since 2025-01-01, all five boroughs; registry filtered to the five NYC counties (configurable in `config/settings.yaml`) |
| Match targets | Owner business names and contractor (applicant) business names |
| Match bands | Auto-match ≥ 92 · Manual review 80–92 · No-match < 80; calibrated on a 200-pair hand-labelled sample (precision / recall per band) |
| Candidate generation | `pg_trgm` trigram similarity with blocking keys, to avoid a full cross-join |
| Spatial reference | WGS84 (EPSG:4326) for source coordinates; NY State Plane Long Island (EPSG:2263, feet) for distance work |
| Spatial QA | Own point-in-polygon tract assignment reconciled against the tract field published by DOB |
| Database | `permits_er`, schemas `raw` → `staging` → `matching` → `mart` |
| Stack | PostgreSQL 18 + PostGIS 3.6.2 (Windows), pg_trgm, fuzzystrmatch; Python 3.14 in WSL Ubuntu (uv), rapidfuzz, SQLAlchemy + psycopg 3, pytest |
| Documentation | Numbered docs: `01_problem_statement`, `02_data_sources`, `03_data_quality_report`, `04_matching_methodology`, `05_findings` |

---

## 4. Data ethics and publishing rules

| Published in this repository | Kept local (git-ignored) |
|---|---|
| Code, SQL, tests, pipeline | Raw source downloads |
| Aggregated results and tract-level maps | Record-level match table (permit ↔ registry ID) |
| Match quality metrics (precision / recall) | Personal-name columns (dropped in staging) |
| Synthetic sample data for tests | Labelled review files |
| Examples using large, well-known entities only | Lead lists naming small businesses or individuals |

Source data remain under the NYC Open Data and Open NY terms of use; see `DATA_LICENSE.md`. Entity matches are probabilistic and must not be read as statements of fact about any business or person.

---

## 5. Chronological log

| Date | Activity | Outcome |
|---|---|---|
| 2026-11-03 | Project kick-off: goal, scope and constraints defined | Four-part scope: ingest → normalise & match → PostGIS → data quality & documentation |
| 2026-11-03 | Dataset research | Datasets A, B, C verified as free, current and licence-compatible |
| 2026-11-03 | Tooling check | PostGIS bundle available for PostgreSQL 18 on Windows; rapidfuzz ships Python 3.14 wheels |
| 2026-11-03 | Planning | Repository structure and stage plan agreed (~35 hours) |
| 2026-11-03 | Publishing review | Privacy and publish / keep-local rules agreed (Section 4) |
| 2026-11-03 | Stage 0 – environment | PostGIS Bundle 3.6.2 for PostgreSQL 18 installed via the OSGeo Windows installer; verified in `pg_available_extensions` |
| 2026-11-04 | Planning | 14-stage progress timeline created |
| 2026-11-26 | Stage 0 – environment | Windows application-control policy blocked a compiled pandas module and PostgreSQL's `unaccent` library; Python moved to WSL Ubuntu (uv, Python 3.14), PostgreSQL + PostGIS kept on Windows, `unaccent` dropped (accent stripping moves to Python) |
| 2026-11-26 | Stage 0 – scaffold | Project structure, config, database setup script and smoke test passing; first push to GitHub |
| 2026-12-29 | Stage 5 – ingestion | Semua 3 sumber berhasil di-load ke raw schema: census_tracts (2,325 baris), registry (2,114,939 baris), permits (341,278 baris); nol error, nol duplikasi |
---

## 6. Pipeline workflow

```
[Socrata APIs]               [DCP shapefile]
 permits · registry           census tracts
        │                          │
        ▼                          ▼
   raw schema  ◄──── load log, row counts
        │
        ▼
   staging schema    normalise names / addresses, drop personal names, DQ checks
        │
        ▼
   matching schema   pg_trgm candidates (blocking) → rapidfuzz scoring
                     → auto / review / no-match bands → labelled sample → precision / recall
        │
        ▼
   PostGIS           point-in-polygon, distance / KNN, tract reconciliation
        │
        ▼
   mart schema       contractor activity · owner entities · tract intensity
        │
        ▼
   docs + README     findings, recommendations, limitations → v1.0 release
```

---

## 7. Progress timeline

| Stage | Output | Status |
|---|---|---|
| 1. Environment setup | PostGIS 3.6.2, `permits_er` database, extensions, schemas | 🔄 In progress (PostGIS ✅) |
| 2. Project setup | Folder structure, .gitignore, .env.example, requirements + lock file, venv, `src/check_setup.py` | 🔄 Verifying |
| 3. Version control | Git history on GitHub, LICENSE, DATA_LICENSE.md | 🔄 Verifying |
| 4. Problem framing | `docs/01_problem_statement.md` | ⬜ Not started |
| 5. Data ingestion | Socrata loader, raw tables, census tracts, load log, `docs/02_data_sources.md` | ⬜ Not started |
| 6. Profiling & baseline DQ | `docs/03_data_quality_report.md` (v1) | ⬜ Not started |
| 7. Normalisation | Python + SQL rules, pytest cases, staging tables | ⬜ Not started |
| 8. Candidate generation | pg_trgm GIN indexes, blocking, `matching.candidates` | ⬜ Not started |
| 9. Scoring & thresholds | Composite score, match bands, labelled sample, `docs/04_matching_methodology.md` | ⬜ Not started |
| 10. Spatial analysis | Point-in-polygon, distance / KNN, tract reconciliation, index benchmarks | ⬜ Not started |
| 11. Lead-scoring mart | Contractor activity, owner entities, tract intensity views | ⬜ Not started |
| 12. Findings & recommendations | `docs/05_findings.md` | ⬜ Not started |
| 13. Pipeline & tests | `pipeline.py` end-to-end run, all tests passing | ⬜ Not started |
| 14. Documentation & release | README, architecture diagram, data dictionary, `v1.0` tag | ⬜ Not started |

Legend: ✅ Done · 🔄 In progress · ⬜ Not started
