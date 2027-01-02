-- Stage 8 QA: coverage, exact-match sanity check, remaining heavy blocking keys.

\echo '--- 1. Coverage: permits with a valid name vs permits with >=1 candidate ---'
SELECT 'applicant' AS target,
       count(*) FILTER (WHERE p.applicant_business_name_norm <> '') AS permits_with_name,
       count(*) FILTER (WHERE p.applicant_business_name_norm <> ''
                        AND EXISTS (SELECT 1 FROM matching.candidates c
                                    WHERE c.work_permit = p.work_permit AND c.match_target = 'applicant')) AS permits_with_candidate
FROM staging.permits_latest p
UNION ALL
SELECT 'owner',
       count(*) FILTER (WHERE p.owner_business_name_norm <> ''
                        AND p.owner_business_name_norm NOT IN ('N/A','NA','OWNERS REP','SELF','NONE','OWNER','-','.')),
       count(*) FILTER (WHERE p.owner_business_name_norm <> ''
                        AND p.owner_business_name_norm NOT IN ('N/A','NA','OWNERS REP','SELF','NONE','OWNER','-','.')
                        AND EXISTS (SELECT 1 FROM matching.candidates c
                                    WHERE c.work_permit = p.work_permit AND c.match_target = 'owner'))
FROM staging.permits_latest p;

\echo '--- 2. Sanity: exact normalized-name pairs missing from candidates (expect 0) ---'
SELECT count(*) AS exact_pairs_missing
FROM staging.permits_latest p
JOIN staging.registry r ON r.current_entity_name_norm = p.applicant_business_name_norm
WHERE p.applicant_business_name_norm <> ''
  AND NOT EXISTS (SELECT 1 FROM matching.candidates c
                  WHERE c.work_permit = p.work_permit
                    AND c.match_target = 'applicant'
                    AND c.dos_id = r.dos_id);

\echo '--- 3. Heaviest remaining blocking keys (applicant) ---'
SELECT blocking_key, count(*) AS total_candidates, count(DISTINCT work_permit) AS n_permits
FROM matching.candidates
WHERE match_target = 'applicant'
GROUP BY blocking_key
ORDER BY total_candidates DESC
LIMIT 10;
