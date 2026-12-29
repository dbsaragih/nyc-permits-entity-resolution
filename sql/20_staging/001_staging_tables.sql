-- Stage 7: staging tables — typed, normalized, deduplicated, personal names dropped

CREATE TABLE IF NOT EXISTS staging.permits (
    work_permit                     TEXT NOT NULL,
    sequence_number                 INTEGER,
    job_filing_number               TEXT,
    borough                         TEXT,
    house_no                        TEXT,
    street_name                     TEXT,
    street_name_norm                TEXT,
    zip_code                        TEXT,
    work_type                       TEXT,
    filing_reason                   TEXT,
    approved_date                   DATE,
    issued_date                     DATE,
    expired_date                    DATE,
    estimated_job_costs             NUMERIC,
    owner_business_name             TEXT,
    owner_business_name_norm        TEXT,
    applicant_business_name         TEXT,
    applicant_business_name_norm    TEXT,
    applicant_business_address      TEXT,
    applicant_business_address_norm TEXT,
    permit_status                   TEXT,
    latitude                        DOUBLE PRECISION,
    longitude                       DOUBLE PRECISION,
    community_board                 TEXT,
    council_district                TEXT,
    bbl                             TEXT,
    census_tract                    TEXT,
    nta                             TEXT,
    PRIMARY KEY (work_permit, sequence_number)
);

CREATE TABLE IF NOT EXISTS staging.registry (
    dos_id                      TEXT PRIMARY KEY,
    current_entity_name         TEXT,
    current_entity_name_norm    TEXT,
    initial_dos_filing_date     DATE,
    county                      TEXT,
    jurisdiction                TEXT,
    entity_type                 TEXT,
    dos_process_address_1       TEXT,
    dos_process_address_1_norm  TEXT,
    dos_process_city            TEXT,
    dos_process_state           TEXT,
    dos_process_zip             TEXT
);

CREATE INDEX IF NOT EXISTS ix_staging_permits_owner_norm ON staging.permits(owner_business_name_norm);
CREATE INDEX IF NOT EXISTS ix_staging_permits_applicant_norm ON staging.permits(applicant_business_name_norm);
CREATE INDEX IF NOT EXISTS ix_staging_registry_name_norm ON staging.registry(current_entity_name_norm);

COMMENT ON TABLE staging.permits IS 'Deduplicated (one row per work_permit+sequence_number), typed, normalized. No personal names.';
COMMENT ON TABLE staging.registry IS 'Deduplicated (one row per dos_id), typed, normalized.';