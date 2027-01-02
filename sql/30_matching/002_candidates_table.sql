-- Stage 8: candidate pairs from blocking + trigram similarity, before final scoring

CREATE TABLE IF NOT EXISTS matching.candidates (
    candidate_id    BIGSERIAL PRIMARY KEY,
    work_permit     TEXT NOT NULL,
    match_target    TEXT NOT NULL,         -- 'owner' | 'applicant'
    permit_name_norm TEXT NOT NULL,
    dos_id          TEXT NOT NULL,
    registry_name_norm TEXT NOT NULL,
    trgm_score      REAL NOT NULL,          -- pg_trgm similarity, 0-1
    blocking_key    TEXT NOT NULL,          -- first token used for blocking
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_candidates_work_permit ON matching.candidates(work_permit);
CREATE INDEX IF NOT EXISTS ix_candidates_dos_id ON matching.candidates(dos_id);

COMMENT ON TABLE matching.candidates IS
    'Candidate (permit, registry) pairs after blocking + pg_trgm filtering. Scored further in Stage 9.';