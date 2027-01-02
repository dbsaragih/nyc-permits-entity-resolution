\echo --- 1. progress per target and tier ---
SELECT target, tier, count(*) AS names,
       count(*) FILTER (WHERE candidates_found = 0) AS zero_candidates
FROM matching.name_progress GROUP BY 1,2 ORDER BY 1,2;

\echo --- 2. final coverage: names and permits with at least one candidate ---
WITH c AS (SELECT DISTINCT target, name_norm FROM matching.name_candidates)
SELECT n.target, count(*) AS names, count(c.name_norm) AS with_candidate,
       round(100.0 * count(c.name_norm) / count(*), 1) AS pct_names,
       sum(n.permits) AS permits,
       sum(n.permits) FILTER (WHERE c.name_norm IS NOT NULL) AS permits_with_candidate,
       round(100.0 * sum(n.permits) FILTER (WHERE c.name_norm IS NOT NULL) / sum(n.permits), 1) AS pct_permits
FROM matching.names_to_match n
LEFT JOIN c ON c.target = n.target AND c.name_norm = n.name_norm
GROUP BY n.target ORDER BY n.target;

\echo --- 3. distinct candidate entities per name (names with candidates) ---
SELECT target, count(*) AS names, min(k) AS min_k,
       percentile_cont(0.5)  WITHIN GROUP (ORDER BY k) AS median_k,
       percentile_cont(0.95) WITHIN GROUP (ORDER BY k) AS p95_k, max(k) AS max_k
FROM (SELECT target, name_norm, count(DISTINCT dos_id) AS k
      FROM matching.name_candidates GROUP BY 1,2) x
GROUP BY target ORDER BY target;

\echo --- 4. sanity: (name, entity) pairs that are exact matches but missing from candidates ---
SELECT n.target, count(*) AS exact_pairs,
       count(*) FILTER (WHERE NOT EXISTS (
         SELECT 1 FROM matching.name_candidates c
         WHERE c.target = n.target AND c.name_norm = n.name_norm AND c.dos_id = r.dos_id)) AS exact_missing
FROM matching.names_to_match n
JOIN staging.registry r ON r.current_entity_name_norm = n.name_norm
GROUP BY n.target ORDER BY n.target;
