-- Stage 0: extensions and schemas for permits_er
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pg_trgm;        -- trigram similarity for fuzzy name matching
CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;  -- levenshtein / soundex helpers
CREATE EXTENSION IF NOT EXISTS unaccent;       -- strip accents during normalisation

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS matching;
CREATE SCHEMA IF NOT EXISTS mart;

COMMENT ON SCHEMA raw      IS 'Untouched source extracts (Socrata API, shapefile)';
COMMENT ON SCHEMA staging  IS 'Typed, cleaned, normalised, personal names removed';
COMMENT ON SCHEMA matching IS 'Candidate pairs, scores, match decisions, review labels';
COMMENT ON SCHEMA mart     IS 'Analysis-ready views: lead scoring, tract summaries';

SELECT postgis_full_version();