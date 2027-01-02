CREATE OR REPLACE FUNCTION matching.expand_abbr(t text) RETURNS text
LANGUAGE plpgsql IMMUTABLE AS $fn$
DECLARE
  r text := t;
  p text[];
  pairs text[][] := ARRAY[
    ['HTG','HEATING'],['HTNG','HEATING'],['PLBG','PLUMBING'],['PLBNG','PLUMBING'],
    ['PLMBG','PLUMBING'],['MGMNT','MANAGEMENT'],['MGMT','MANAGEMENT'],['BLDG','BUILDING'],
    ['CONSTR','CONSTRUCTION'],['CONST','CONSTRUCTION'],['SVC','SERVICE'],['SVCS','SERVICES'],
    ['SERV','SERVICE'],['MECHAN','MECHANICAL'],['RENO','RENOVATION']];
BEGIN
  FOREACH p SLICE 1 IN ARRAY pairs LOOP
    r := regexp_replace(r, '\m' || p[1] || '\M', p[2], 'g');
  END LOOP;
  RETURN r;
END $fn$;

DROP TABLE IF EXISTS matching.name_candidates, matching.name_progress, matching.names_to_match;

CREATE TABLE matching.names_to_match AS
SELECT target, name_norm, matching.expand_abbr(name_norm) AS expanded, count(*) AS permits
FROM (
  SELECT 'applicant'::text AS target, applicant_business_name_norm AS name_norm
  FROM staging.permits_latest
  WHERE applicant_business_name_norm IS NOT NULL
    AND NOT staging.is_placeholder_name(applicant_business_name_norm)
  UNION ALL
  SELECT 'owner'::text, owner_business_name_norm
  FROM staging.permits_latest
  WHERE owner_business_name_norm IS NOT NULL
    AND NOT staging.is_placeholder_name(owner_business_name_norm)
) x
GROUP BY target, name_norm;
ALTER TABLE matching.names_to_match ADD PRIMARY KEY (target, name_norm);

CREATE TABLE matching.name_candidates AS
SELECT 'applicant'::text AS target, ''::text AS name_norm, ''::text AS query_variant,
       1::smallint AS tier, r.dos_id, 0::real AS trgm_score, 0::int AS rank_in_name
FROM staging.registry r WHERE false;
ALTER TABLE matching.name_candidates ADD PRIMARY KEY (target, name_norm, query_variant, dos_id);
CREATE INDEX ix_name_candidates_dos_id ON matching.name_candidates (dos_id);

CREATE TABLE matching.name_progress (
  target text NOT NULL, name_norm text NOT NULL, tier smallint NOT NULL,
  candidates_found int NOT NULL, finished_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (target, name_norm, tier));

SELECT target, count(*) AS names, count(*) FILTER (WHERE expanded <> name_norm) AS with_expansion,
       sum(permits) AS permits
FROM matching.names_to_match GROUP BY target ORDER BY target;
