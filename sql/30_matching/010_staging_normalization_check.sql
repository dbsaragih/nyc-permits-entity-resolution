-- Stage 8 check (read-only): does staging hold the CURRENT normalization?

\echo '--- 1. Rows whose stored *_norm differs from what the current function produces ---'
SELECT 'permits_latest applicant' AS col, count(*) AS rows_checked,
       count(*) FILTER (WHERE applicant_business_name_norm
             IS DISTINCT FROM staging.normalize_business_name(applicant_business_name)) AS stale_rows
FROM staging.permits_latest
UNION ALL
SELECT 'permits_latest owner', count(*),
       count(*) FILTER (WHERE owner_business_name_norm
             IS DISTINCT FROM staging.normalize_business_name(owner_business_name))
FROM staging.permits_latest
UNION ALL
SELECT 'registry', count(*),
       count(*) FILTER (WHERE current_entity_name_norm
             IS DISTINCT FROM staging.normalize_business_name(current_entity_name))
FROM staging.registry;

\echo '--- 2. Distinct normalized names still containing - / ( ) * # ---'
SELECT 'applicant' AS col,
       count(DISTINCT applicant_business_name_norm) FILTER (WHERE applicant_business_name_norm ~ '[-/()*#]') AS names_with_punct,
       count(DISTINCT applicant_business_name_norm) AS distinct_names
FROM staging.permits_latest
UNION ALL
SELECT 'owner',
       count(DISTINCT owner_business_name_norm) FILTER (WHERE owner_business_name_norm ~ '[-/()*#]'),
       count(DISTINCT owner_business_name_norm)
FROM staging.permits_latest
UNION ALL
SELECT 'registry',
       count(DISTINCT current_entity_name_norm) FILTER (WHERE current_entity_name_norm ~ '[-/()*#]'),
       count(DISTINCT current_entity_name_norm)
FROM staging.registry;

\echo '--- 3. Raw applicant names ending with * : by length ---'
SELECT length(applicant_business_name) AS len,
       count(*) AS permits,
       count(DISTINCT applicant_business_name) AS distinct_names
FROM staging.permits_latest
WHERE applicant_business_name LIKE '%*'
GROUP BY 1 ORDER BY 1;

\echo '--- 3b. Raw applicant names of length 25: how many end with * ---'
SELECT count(DISTINCT applicant_business_name) FILTER (WHERE applicant_business_name LIKE '%*') AS len25_ending_star,
       count(DISTINCT applicant_business_name) AS len25_all
FROM staging.permits_latest
WHERE length(applicant_business_name) = 25;

\echo '--- 4. Owner raw-length histogram, lengths 30-45 ---'
SELECT length(owner_business_name) AS len, count(*) AS permits
FROM staging.permits_latest
WHERE length(owner_business_name) BETWEEN 30 AND 45
GROUP BY 1 ORDER BY 1;
