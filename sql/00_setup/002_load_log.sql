-- Stage 5: tracks every ingestion run, for reproducibility and debugging
CREATE TABLE IF NOT EXISTS raw.load_log (
    load_id       BIGSERIAL PRIMARY KEY,
    source_name   TEXT NOT NULL,          -- 'permits' | 'registry' | 'census_tracts'
    dataset_id    TEXT NOT NULL,          -- Socrata 4x4 id, e.g. 'rbx6-tga4'
    started_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    finished_at   TIMESTAMPTZ,
    rows_fetched  INTEGER,
    rows_inserted INTEGER,
    status        TEXT NOT NULL DEFAULT 'running',  -- 'running' | 'success' | 'failed'
    error_message TEXT
);

COMMENT ON TABLE raw.load_log IS 'One row per ingestion run; used for reproducibility and troubleshooting.';