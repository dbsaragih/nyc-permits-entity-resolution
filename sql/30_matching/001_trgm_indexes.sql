-- Stage 8: trigram indexes for fast similarity search on normalized business names

CREATE INDEX IF NOT EXISTS ix_staging_registry_name_trgm
    ON staging.registry USING GIN (current_entity_name_norm gin_trgm_ops);

CREATE INDEX IF NOT EXISTS ix_staging_permits_owner_trgm
    ON staging.permits USING GIN (owner_business_name_norm gin_trgm_ops);

CREATE INDEX IF NOT EXISTS ix_staging_permits_applicant_trgm
    ON staging.permits USING GIN (applicant_business_name_norm gin_trgm_ops);