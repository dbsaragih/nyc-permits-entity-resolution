-- Stage 5: raw ingestion tables (append-only snapshots, one row per load)

CREATE TABLE IF NOT EXISTS raw.permits (
    raw_id          BIGSERIAL PRIMARY KEY,
    load_id         BIGINT REFERENCES raw.load_log(load_id),
    loaded_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    job_filing_number TEXT, work_permit TEXT, sequence_number TEXT, filing_reason TEXT,
    house_no TEXT, street_name TEXT, borough TEXT, lot TEXT, bin TEXT, block TEXT,
    c_b_no TEXT, work_on_floor TEXT, work_type TEXT, permittee_s_license_type TEXT,
    applicant_license TEXT, applicant_first_name TEXT, applicant_middle_name TEXT,
    applicant_last_name TEXT, applicant_business_name TEXT, applicant_business_address TEXT,
    filing_representative_first_name TEXT, filing_representative_last_name TEXT,
    filing_representative_business_name TEXT, approved_date TEXT, issued_date TEXT,
    expired_date TEXT, job_description TEXT, estimated_job_costs TEXT,
    owner_business_name TEXT, owner_name TEXT, permit_status TEXT, tracking_number TEXT,
    zip_code TEXT, latitude TEXT, longitude TEXT, community_board TEXT,
    council_district TEXT, bbl TEXT, census_tract TEXT, nta TEXT
);
CREATE INDEX IF NOT EXISTS ix_raw_permits_load_id ON raw.permits(load_id);

CREATE TABLE IF NOT EXISTS raw.registry (
    raw_id          BIGSERIAL PRIMARY KEY,
    load_id         BIGINT REFERENCES raw.load_log(load_id),
    loaded_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    dos_id TEXT, current_entity_name TEXT, initial_dos_filing_date TEXT,
    county TEXT, jurisdiction TEXT, entity_type TEXT, dos_process_name TEXT,
    dos_process_address_1 TEXT, dos_process_city TEXT, dos_process_state TEXT,
    dos_process_zip TEXT
);
CREATE INDEX IF NOT EXISTS ix_raw_registry_load_id ON raw.registry(load_id);

CREATE TABLE IF NOT EXISTS raw.census_tracts (
    raw_id          BIGSERIAL PRIMARY KEY,
    load_id         BIGINT REFERENCES raw.load_log(load_id),
    loaded_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    ctlabel TEXT, borocode TEXT, boroname TEXT, ct2020 TEXT, boroct2020 TEXT,
    cdeligibil TEXT, ntaname TEXT, nta2020 TEXT, cdta2020 TEXT, cdtaname TEXT,
    geoid TEXT, shape_leng TEXT, shape_area TEXT,
    geom geometry(MultiPolygon, 4326)
);
CREATE INDEX IF NOT EXISTS ix_raw_census_tracts_geom ON raw.census_tracts USING GIST(geom);

COMMENT ON TABLE raw.permits IS 'Raw snapshot of DOB NOW: Build – Approved Permits (all text columns; typed in staging)';
COMMENT ON TABLE raw.registry IS 'Raw snapshot of NYS Active Corporations registry';
COMMENT ON TABLE raw.census_tracts IS 'Raw snapshot of NYC 2020 Census Tracts, geometry loaded directly from API GeoJSON';