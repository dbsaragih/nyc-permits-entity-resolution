\timing on
SELECT setseed(0.42);
CREATE TEMP TABLE s AS
SELECT name, tgt FROM (
  SELECT DISTINCT applicant_business_name_norm AS name, 'applicant' AS tgt
  FROM staging.permits_latest
  WHERE applicant_business_name_norm IS NOT NULL
    AND NOT staging.is_placeholder_name(applicant_business_name_norm)
  UNION ALL
  SELECT DISTINCT owner_business_name_norm, 'owner'
  FROM staging.permits_latest
  WHERE owner_business_name_norm IS NOT NULL
    AND NOT staging.is_placeholder_name(owner_business_name_norm)
) x ORDER BY random() LIMIT 200;

SELECT tgt, count(*) AS names_sampled FROM s GROUP BY tgt;

\echo --- threshold 0.5 ---
SET pg_trgm.similarity_threshold = 0.5;
CREATE TEMP TABLE c05 AS
SELECT s.tgt, s.name,
       (SELECT count(*) FROM staging.registry r
         WHERE r.current_entity_name_norm % s.name) AS n
FROM s;
SELECT tgt, count(*) AS names, sum(n) AS total_pairs,
       percentile_cont(0.5)  WITHIN GROUP (ORDER BY n) AS median_n,
       percentile_cont(0.95) WITHIN GROUP (ORDER BY n) AS p95_n,
       max(n) AS max_n, count(*) FILTER (WHERE n = 0) AS names_without_candidate
FROM c05 GROUP BY tgt ORDER BY tgt;

\echo --- threshold 0.6 ---
SET pg_trgm.similarity_threshold = 0.6;
CREATE TEMP TABLE c06 AS
SELECT s.tgt, s.name,
       (SELECT count(*) FROM staging.registry r
         WHERE r.current_entity_name_norm % s.name) AS n
FROM s;
SELECT tgt, count(*) AS names, sum(n) AS total_pairs,
       percentile_cont(0.5)  WITHIN GROUP (ORDER BY n) AS median_n,
       percentile_cont(0.95) WITHIN GROUP (ORDER BY n) AS p95_n,
       max(n) AS max_n, count(*) FILTER (WHERE n = 0) AS names_without_candidate
FROM c06 GROUP BY tgt ORDER BY tgt;

\echo --- names without candidate at 0.5 (up to 20) ---
SELECT tgt, name FROM c05 WHERE n = 0 LIMIT 20;
