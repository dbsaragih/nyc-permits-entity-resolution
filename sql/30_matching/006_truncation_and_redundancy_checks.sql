-- Stage 8 QA: (1) is business-name text truncated at the source? (2) how redundant are candidates?

\echo '--- 1a. Max length and length-25 counts (original, un-normalized names) ---'
SELECT 'applicant' AS col,
       max(length(applicant_business_name)) AS max_len,
       count(*) FILTER (WHERE length(applicant_business_name) = 25) AS len_eq_25,
       count(*) FILTER (WHERE length(applicant_business_name) > 25) AS len_gt_25,
       count(*) FILTER (WHERE applicant_business_name <> '') AS non_empty
FROM staging.permits_latest
UNION ALL
SELECT 'owner',
       max(length(owner_business_name)),
       count(*) FILTER (WHERE length(owner_business_name) = 25),
       count(*) FILTER (WHERE length(owner_business_name) > 25),
       count(*) FILTER (WHERE owner_business_name <> '')
FROM staging.permits_latest
UNION ALL
SELECT 'registry',
       max(length(current_entity_name)),
       count(*) FILTER (WHERE length(current_entity_name) = 25),
       count(*) FILTER (WHERE length(current_entity_name) > 25),
       count(*) FILTER (WHERE current_entity_name <> '')
FROM staging.registry;

\echo '--- 1b. Applicant name length histogram around 25 ---'
SELECT length(applicant_business_name) AS len, count(*) AS permits
FROM staging.permits_latest
WHERE length(applicant_business_name) BETWEEN 21 AND 29
GROUP BY 1 ORDER BY 1;

\echo '--- 1c. Owner name length histogram around 25 ---'
SELECT length(owner_business_name) AS len, count(*) AS permits
FROM staging.permits_latest
WHERE length(owner_business_name) BETWEEN 21 AND 29
GROUP BY 1 ORDER BY 1;

\echo '--- 1d. Permit-level vs name-level candidate pairs (current v2 candidates) ---'
SELECT match_target,
       count(*) AS permit_level_pairs,
       count(DISTINCT (permit_name_norm, dos_id)) AS name_level_pairs
FROM matching.candidates
GROUP BY match_target;
