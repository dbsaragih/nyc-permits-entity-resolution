-- Stage 8 diagnostic (read-only): are applicant names of raw length 25 truncated prefixes
-- of longer registry names? Also: what do applicant names longer than 25 look like?
-- Normalized names contain no %, _ or \ (turned into spaces), so LIKE 'name%' is safe.

\echo '--- 0. trigram indexes present? (expect 3 rows) ---'
SELECT indexname FROM pg_indexes
WHERE schemaname = 'staging' AND indexname LIKE '%trgm%' ORDER BY indexname;

\echo '--- 1. Distinct normalized applicant names: all vs raw length 25 ---'
SELECT count(DISTINCT applicant_business_name_norm) AS distinct_all,
       count(DISTINCT applicant_business_name_norm) FILTER (WHERE length(applicant_business_name) = 25) AS distinct_len25
FROM staging.permits_latest
WHERE NOT staging.is_placeholder_name(applicant_business_name_norm);

SELECT setseed(0.42);

CREATE TEMP TABLE trunc_names AS
SELECT name_norm
FROM (
    SELECT DISTINCT applicant_business_name_norm AS name_norm
    FROM staging.permits_latest
    WHERE length(applicant_business_name) = 25
      AND NOT staging.is_placeholder_name(applicant_business_name_norm)
) d
ORDER BY random()
LIMIT 200;

CREATE TEMP TABLE trunc_result AS
SELECT t.name_norm, k.n_exact, k.n_longer
FROM trunc_names t
CROSS JOIN LATERAL (
    SELECT count(*) FILTER (WHERE r.current_entity_name_norm =  t.name_norm) AS n_exact,
           count(*) FILTER (WHERE r.current_entity_name_norm <> t.name_norm) AS n_longer
    FROM staging.registry r
    WHERE r.current_entity_name_norm LIKE t.name_norm || '%'
) k;

\echo '--- 2. Length-25 applicant names (200 distinct sampled): registry prefix matches ---'
SELECT CASE
         WHEN n_longer > 0 THEN '1. >=1 longer registry name starts with it (likely truncated)'
         WHEN n_exact  > 0 THEN '2. only an identical registry name (complete name)'
         ELSE                   '3. no registry name starts with it'
       END AS outcome,
       count(*) AS n_names
FROM trunc_result
GROUP BY 1 ORDER BY 1;

\echo '--- 3. Ambiguity: number of longer registry names per truncated name ---'
SELECT count(*) AS names_with_longer_match,
       min(n_longer) AS min_longer,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY n_longer) AS median_longer,
       percentile_cont(0.95) WITHIN GROUP (ORDER BY n_longer) AS p95_longer,
       max(n_longer) AS max_longer
FROM trunc_result WHERE n_longer > 0;

\echo '--- 4. Examples: truncated applicant name -> longer registry names ---'
SELECT t.name_norm AS applicant_25, x.current_entity_name_norm AS registry_name
FROM (SELECT name_norm FROM trunc_result WHERE n_longer > 0 ORDER BY name_norm LIMIT 10) t
CROSS JOIN LATERAL (
    SELECT r.current_entity_name_norm
    FROM staging.registry r
    WHERE r.current_entity_name_norm LIKE t.name_norm || '%'
      AND r.current_entity_name_norm <> t.name_norm
    LIMIT 2
) x;

\echo '--- 5. Applicant names longer than 25 characters (most frequent) ---'
SELECT applicant_business_name, length(applicant_business_name) AS len, count(*) AS permits
FROM staging.permits_latest
WHERE length(applicant_business_name) > 25
GROUP BY applicant_business_name
ORDER BY permits DESC
LIMIT 10;
