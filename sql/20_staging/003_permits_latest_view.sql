-- Stage 7: one row per work_permit (latest sequence_number), used for matching & spatial
-- analysis. staging.permits itself keeps every version for history/audit purposes.

CREATE OR REPLACE VIEW staging.permits_latest AS
SELECT DISTINCT ON (work_permit) *
FROM staging.permits
ORDER BY work_permit, sequence_number DESC;

COMMENT ON VIEW staging.permits_latest IS
    'One row per work_permit (latest revision only). Use this view, not staging.permits, for Stage 8+ matching and spatial analysis.';