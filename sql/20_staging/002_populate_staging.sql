-- Stage 7: populate staging from raw, deduplicating and typing as we go.
-- Rows that fail to cast (bad dates/numbers) become NULL rather than being dropped,
-- so they stay usable for matching even if unusable for spatial analysis.

TRUNCATE TABLE staging.permits;

INSERT INTO staging.permits (
    work_permit, sequence_number, job_filing_number, borough, house_no,
    street_name, street_name_norm, zip_code, work_type, filing_reason,
    approved_date, issued_date, expired_date, estimated_job_costs,
    owner_business_name, owner_business_name_norm,
    applicant_business_name, applicant_business_name_norm,
    applicant_business_address, applicant_business_address_norm,
    permit_status, latitude, longitude, community_board, council_district,
    bbl, census_tract, nta
)
SELECT DISTINCT ON (work_permit, sequence_number)
    work_permit,
    coalesce(NULLIF(sequence_number, ''), '0')::INTEGER,
    job_filing_number,
    borough,
    house_no,
    street_name,
    staging.normalize_address(street_name),
    zip_code,
    work_type,
    filing_reason,
    NULLIF(approved_date, '')::DATE,
    NULLIF(issued_date, '')::DATE,
    NULLIF(expired_date, '')::DATE,
    NULLIF(estimated_job_costs, '')::NUMERIC,
    owner_business_name,
    staging.normalize_business_name(owner_business_name),
    applicant_business_name,
    staging.normalize_business_name(applicant_business_name),
    applicant_business_address,
    staging.normalize_address(applicant_business_address),
    permit_status,
    NULLIF(latitude, '')::DOUBLE PRECISION,
    NULLIF(longitude, '')::DOUBLE PRECISION,
    community_board,
    council_district,
    bbl,
    census_tract,
    nta
FROM raw.permits
ORDER BY work_permit, sequence_number, raw_id;

TRUNCATE TABLE staging.registry;

INSERT INTO staging.registry (
    dos_id, current_entity_name, current_entity_name_norm,
    initial_dos_filing_date, county, jurisdiction, entity_type,
    dos_process_address_1, dos_process_address_1_norm,
    dos_process_city, dos_process_state, dos_process_zip
)
SELECT DISTINCT ON (dos_id)
    dos_id,
    current_entity_name,
    staging.normalize_business_name(current_entity_name),
    NULLIF(initial_dos_filing_date, '')::DATE,
    county,
    jurisdiction,
    entity_type,
    dos_process_address_1,
    staging.normalize_address(dos_process_address_1),
    dos_process_city,
    dos_process_state,
    dos_process_zip
FROM raw.registry
ORDER BY dos_id, raw_id;