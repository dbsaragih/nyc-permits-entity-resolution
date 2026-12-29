# 01 – Problem Statement

## Business context

Commodity traders, lead-generation firms and B2B sales teams often need to answer a
simple question that public data does not answer directly: **which legal entity is
behind a given address or project, and how active is that entity right now?**

Building-permit data tells a city "something is being built here, by this business
name." Company-registry data tells the state "this legal entity exists and is
active." Neither dataset alone links the two. In practice, the same company appears
under slightly different spellings, abbreviations, or address formats across the
two sources, so a simple exact-match join misses the majority of true pairs.

## Problem statement

Given two independently maintained, publicly available datasets — NYC building
permits and the New York State company registry — **resolve each permit's owner
and contractor business names to a specific registry entity**, with a quantified
confidence level, and use the geocoded permit locations to summarise construction
activity by census tract.

This is the same class of problem a data engineer is asked to automate for lead
scoring: *"join these two systems of record that were never designed to be
joined."*

## Why this matters (use cases)

- **Lead generation**: identify active companies with recent construction permits,
  by geography or activity volume.
- **Compliance / KYC-style checks**: confirm that a permit's named business is a
  currently active, registered legal entity.
- **Market intelligence**: measure construction activity by census tract, borough,
  or time period, grounded in both city and state records.

## Scope of this project

| In scope | Out of scope |
|---|---|
| Permits issued since 2025-01-01, all 5 boroughs | Permits before 2025 |
| Matching to *active* NY State corporations | Dissolved/inactive entities (not published by NYS) |
| Owner and contractor business-name matching | Matching on permit applicant's personal name |
| Point-in-polygon and distance analysis by census tract | Full geocoding pipeline (coordinates already provided by DOB) |

## Key questions this project answers

1. What share of permits can be confidently (auto-match) linked to a registered
   company, and what share needs manual review or has no match?
2. Does the entity-resolution tract assignment agree with the tract already
   published by DOB? (a built-in data-quality check)
3. Which census tracts show the highest construction activity, and by which
   contractors or owner entities?

## Success criteria

- Reproducible pipeline: runs end-to-end from an empty database using only public
  APIs.
- Match quality: precision and recall reported per threshold band, measured
  against a hand-labelled sample.
- Clear limitations stated (see `docs/00_project_log.md`, Section 2): registry
  covers active entities only; matches are probabilistic, not certifications.