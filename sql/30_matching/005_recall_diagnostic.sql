-- Stage 8 QA (recall diagnostic): for a random sample of permits that ended up with ZERO
-- candidates, search the registry WITHOUT blocking (trigram threshold 0.3 only) and see
-- how similar their best registry name is.

SET pg_trgm.similarity_threshold = 0.3;
SELECT setseed(0.42);

CREATE TEMP TABLE sample_lost AS
(
    SELECT 'applicant'::text AS target, p.work_permit, p.applicant_business_name_norm AS name_norm
    FROM staging.permits_latest p
    WHERE p.applicant_business_name_norm <> ''
      AND NOT EXISTS (SELECT 1 FROM matching.candidates c
                      WHERE c.work_permit = p.work_permit AND c.match_target = 'applicant')
    ORDER BY random()
    LIMIT 200
)
UNION ALL
(
    SELECT 'owner', p.work_permit, p.owner_business_name_norm
    FROM staging.permits_latest p
    WHERE p.owner_business_name_norm <> ''
      AND p.owner_business_name_norm NOT IN ('N/A','NA','OWNERS REP','SELF','NONE','OWNER','-','.')
      AND NOT EXISTS (SELECT 1 FROM matching.candidates c
                      WHERE c.work_permit = p.work_permit AND c.match_target = 'owner')
    ORDER BY random()
    LIMIT 200
);

CREATE TEMP TABLE sample_best AS
SELECT s.target, s.work_permit, s.name_norm, b.registry_name_norm, b.sim
FROM sample_lost s
LEFT JOIN LATERAL (
    SELECT r.current_entity_name_norm AS registry_name_norm,
           similarity(s.name_norm, r.current_entity_name_norm) AS sim
    FROM staging.registry r
    WHERE s.name_norm % r.current_entity_name_norm
    ORDER BY similarity(s.name_norm, r.current_entity_name_norm) DESC
    LIMIT 1
) b ON true;

\echo '--- A. Best registry similarity for permits with ZERO candidates (200 sampled per target) ---'
SELECT target,
       CASE
         WHEN sim IS NULL THEN '1. no registry name >= 0.3'
         WHEN sim < 0.4   THEN '2. best 0.3-0.4 (cut by threshold)'
         WHEN sim < 0.6   THEN '3. best 0.4-0.6 (cut by blocking)'
         ELSE                  '4. best >= 0.6 (cut by blocking, likely real match)'
       END AS best_similarity_band,
       count(*) AS n_sampled
FROM sample_best
GROUP BY target, 2
ORDER BY target, 2;

\echo '--- B. Examples of the most similar names that were lost (best >= 0.5) ---'
SELECT target, name_norm AS permit_name, registry_name_norm AS best_registry_name,
       round(sim::numeric, 2) AS sim
FROM sample_best
WHERE sim >= 0.5
ORDER BY sim DESC
LIMIT 20;

\echo '--- C. Distinct normalized names vs permits ---'
SELECT 'applicant' AS target,
       count(DISTINCT applicant_business_name_norm) FILTER (WHERE applicant_business_name_norm <> '') AS distinct_names,
       count(*) FILTER (WHERE applicant_business_name_norm <> '') AS permits_with_name
FROM staging.permits_latest
UNION ALL
SELECT 'owner',
       count(DISTINCT owner_business_name_norm) FILTER (WHERE owner_business_name_norm <> ''
              AND owner_business_name_norm NOT IN ('N/A','NA','OWNERS REP','SELF','NONE','OWNER','-','.')),
       count(*) FILTER (WHERE owner_business_name_norm <> ''
              AND owner_business_name_norm NOT IN ('N/A','NA','OWNERS REP','SELF','NONE','OWNER','-','.'))
FROM staging.permits_latest;
