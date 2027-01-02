-- Stage 8 diagnostic (read-only), part 2:
--  A. Would the plain trigram path already find the longer registry names behind length-25 names?
--  B. What do length-25 names look like when NO registry name starts with them?
--  C. Is there a second cut-off length (applicant max length is exactly 35)?
-- Fresh random sample of 300 distinct names (not the same sample as script 008).
-- Requires the trigram indexes from 001_trgm_indexes.sql.

SET pg_trgm.similarity_threshold = 0.3;
SELECT setseed(0.42);

CREATE TEMP TABLE cand AS
SELECT name_norm
FROM (
    SELECT DISTINCT applicant_business_name_norm AS name_norm
    FROM staging.permits_latest
    WHERE length(applicant_business_name) = 25
      AND NOT staging.is_placeholder_name(applicant_business_name_norm)
) d
ORDER BY random()
LIMIT 300;

CREATE TEMP TABLE has_prefix AS
SELECT DISTINCT c.name_norm
FROM cand c
JOIN staging.registry r ON r.current_entity_name_norm LIKE c.name_norm || '%';

CREATE TEMP TABLE prefix_pairs AS
SELECT c.name_norm,
       r.current_entity_name_norm AS registry_name_norm,
       similarity(c.name_norm, r.current_entity_name_norm) AS sim
FROM cand c
JOIN staging.registry r ON r.current_entity_name_norm LIKE c.name_norm || '%'
WHERE r.current_entity_name_norm <> c.name_norm;

\echo '--- Sample composition ---'
SELECT (SELECT count(*) FROM cand) AS sampled,
       (SELECT count(*) FROM has_prefix) AS with_any_prefix_match,
       (SELECT count(DISTINCT name_norm) FROM prefix_pairs) AS with_longer_prefix_match;

\echo '--- A. Names with a LONGER registry name starting with them: found by plain trigram search? ---'
SELECT count(*) AS names_with_longer_prefix_match,
       count(*) FILTER (WHERE best >= 0.4) AS found_by_trgm_at_0_4,
       count(*) FILTER (WHERE best >= 0.3 AND best < 0.4) AS found_only_at_0_3,
       count(*) FILTER (WHERE best < 0.3) AS missed_by_trgm_path
FROM (SELECT name_norm, max(sim) AS best FROM prefix_pairs GROUP BY name_norm) t;

CREATE TEMP TABLE no_prefix AS
SELECT c.name_norm
FROM cand c
WHERE NOT EXISTS (SELECT 1 FROM has_prefix h WHERE h.name_norm = c.name_norm)
ORDER BY random()
LIMIT 100;

CREATE TEMP TABLE no_prefix_best AS
SELECT n.name_norm, b.registry_name_norm, b.sim
FROM no_prefix n
LEFT JOIN LATERAL (
    SELECT r.current_entity_name_norm AS registry_name_norm,
           similarity(n.name_norm, r.current_entity_name_norm) AS sim
    FROM staging.registry r
    WHERE n.name_norm % r.current_entity_name_norm
    ORDER BY sim DESC
    LIMIT 1
) b ON true;

\echo '--- B1. Names with NO registry name starting with them (up to 100): closest registry name ---'
SELECT CASE
         WHEN sim IS NULL THEN '1. no registry name with similarity >= 0.3'
         WHEN sim < 0.6   THEN '2. closest registry name 0.3-0.6'
         ELSE                  '3. closest registry name >= 0.6'
       END AS closest_band,
       count(*) AS n_names
FROM no_prefix_best
GROUP BY 1 ORDER BY 1;

\echo '--- B2. Examples (20 random) ---'
SELECT name_norm AS applicant_25, registry_name_norm AS closest_registry_name,
       round(sim::numeric, 2) AS sim
FROM no_prefix_best
ORDER BY random()
LIMIT 20;

\echo '--- C1. Applicant raw-length histogram, lengths >= 30 ---'
SELECT length(applicant_business_name) AS len, count(*) AS permits
FROM staging.permits_latest
WHERE length(applicant_business_name) >= 30
GROUP BY 1 ORDER BY 1;

\echo '--- C2. Owner raw-length histogram, lengths >= 44 ---'
SELECT length(owner_business_name) AS len, count(*) AS permits
FROM staging.permits_latest
WHERE length(owner_business_name) >= 44
GROUP BY 1 ORDER BY 1;
