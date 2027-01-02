-- Stage 8 benchmark (read-only): name-level trigram search WITHOUT token blocking.
-- Reproducible sample of 200 distinct applicant names; reports volume and timing
-- at two similarity thresholds.

\echo '--- trigram indexes present? (expect 3 rows) ---'
SELECT indexname FROM pg_indexes
WHERE schemaname = 'staging' AND indexname LIKE '%trgm%'
ORDER BY indexname;

SELECT setseed(0.42);

CREATE TEMP TABLE bench_names AS
SELECT name_norm
FROM (
    SELECT DISTINCT applicant_business_name_norm AS name_norm
    FROM staging.permits_latest
    WHERE NOT staging.is_placeholder_name(applicant_business_name_norm)
) d
ORDER BY random()
LIMIT 200;

\timing on

\echo '--- threshold 0.4 ---'
SET pg_trgm.similarity_threshold = 0.4;
SELECT count(*) AS names_sampled,
       sum(k.n) AS total_pairs,
       round(avg(k.n), 1) AS avg_per_name,
       max(k.n) AS max_per_name,
       count(*) FILTER (WHERE k.n = 0) AS names_without_candidate
FROM bench_names b
CROSS JOIN LATERAL (
    SELECT count(*) AS n
    FROM staging.registry r
    WHERE b.name_norm % r.current_entity_name_norm
) k;

\echo '--- threshold 0.3 ---'
SET pg_trgm.similarity_threshold = 0.3;
SELECT count(*) AS names_sampled,
       sum(k.n) AS total_pairs,
       round(avg(k.n), 1) AS avg_per_name,
       max(k.n) AS max_per_name,
       count(*) FILTER (WHERE k.n = 0) AS names_without_candidate
FROM bench_names b
CROSS JOIN LATERAL (
    SELECT count(*) AS n
    FROM staging.registry r
    WHERE b.name_norm % r.current_entity_name_norm
) k;
