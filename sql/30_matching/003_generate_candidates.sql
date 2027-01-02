-- Stage 8 (v2): generate candidates with tighter blocking.
-- Blocking key uses TWO tokens when the first token is short (<=2 chars),
-- since a single short token (A, J, M...) is too common to block effectively.

SET pg_trgm.similarity_threshold = 0.4;

TRUNCATE TABLE matching.candidates;

CREATE OR REPLACE FUNCTION staging.blocking_key(name_norm TEXT)
RETURNS TEXT AS $$
DECLARE
    first_tok TEXT := split_part(name_norm, ' ', 1);
    second_tok TEXT := split_part(name_norm, ' ', 2);
BEGIN
    IF length(first_tok) <= 2 AND second_tok != '' THEN
        RETURN first_tok || ' ' || second_tok;
    END IF;
    RETURN first_tok;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

INSERT INTO matching.candidates (
    work_permit, match_target, permit_name_norm, dos_id, registry_name_norm,
    trgm_score, blocking_key
)
SELECT
    p.work_permit, 'applicant', p.applicant_business_name_norm,
    r.dos_id, r.current_entity_name_norm,
    similarity(p.applicant_business_name_norm, r.current_entity_name_norm),
    staging.blocking_key(p.applicant_business_name_norm)
FROM staging.permits_latest p
JOIN staging.registry r
  ON staging.blocking_key(p.applicant_business_name_norm) = staging.blocking_key(r.current_entity_name_norm)
 AND p.applicant_business_name_norm % r.current_entity_name_norm
WHERE p.applicant_business_name_norm != '';

INSERT INTO matching.candidates (
    work_permit, match_target, permit_name_norm, dos_id, registry_name_norm,
    trgm_score, blocking_key
)
SELECT
    p.work_permit, 'owner', p.owner_business_name_norm,
    r.dos_id, r.current_entity_name_norm,
    similarity(p.owner_business_name_norm, r.current_entity_name_norm),
    staging.blocking_key(p.owner_business_name_norm)
FROM staging.permits_latest p
JOIN staging.registry r
  ON staging.blocking_key(p.owner_business_name_norm) = staging.blocking_key(r.current_entity_name_norm)
 AND p.owner_business_name_norm % r.current_entity_name_norm
WHERE p.owner_business_name_norm != ''
  AND p.owner_business_name_norm NOT IN ('N/A', 'NA', 'OWNERS REP', 'SELF', 'NONE', 'OWNER', '-', '.');
