\timing on
CREATE FUNCTION pg_temp.expand_abbr(t text) RETURNS text LANGUAGE plpgsql AS $fn$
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

\echo --- applicant names containing a dictionary abbreviation ---
SELECT count(*) AS distinct_names_with_abbrev
FROM (SELECT DISTINCT applicant_business_name_norm AS name
      FROM staging.permits_latest
      WHERE applicant_business_name_norm IS NOT NULL
        AND NOT staging.is_placeholder_name(applicant_business_name_norm)
        AND applicant_business_name_norm ~ '\m(HTG|HTNG|PLBG|PLBNG|PLMBG|MGMNT|MGMT|BLDG|CONSTR|CONST|SVC|SVCS|SERV|MECHAN|RENO)\M') x;

SELECT setseed(0.42);
CREATE TEMP TABLE s AS
SELECT name, pg_temp.expand_abbr(name) AS expanded FROM (
  SELECT DISTINCT applicant_business_name_norm AS name
  FROM staging.permits_latest
  WHERE applicant_business_name_norm IS NOT NULL
    AND NOT staging.is_placeholder_name(applicant_business_name_norm)
    AND applicant_business_name_norm ~ '\m(HTG|HTNG|PLBG|PLBNG|PLMBG|MGMNT|MGMT|BLDG|CONSTR|CONST|SVC|SVCS|SERV|MECHAN|RENO)\M'
) x ORDER BY random() LIMIT 200;

SET pg_trgm.similarity_threshold = 0.3;
CREATE TEMP TABLE r AS
SELECT s.name, s.expanded,
  (SELECT max(similarity(g.current_entity_name_norm, s.name))
     FROM staging.registry g WHERE g.current_entity_name_norm % s.name) AS sim_orig,
  (SELECT max(similarity(g.current_entity_name_norm, s.expanded))
     FROM staging.registry g WHERE g.current_entity_name_norm % s.expanded) AS sim_exp
FROM s;

\echo --- best similarity: original vs expanded (threshold floor 0.3) ---
SELECT count(*) AS names,
  count(*) FILTER (WHERE coalesce(sim_orig,0) >= 0.5) AS orig_ge_05,
  count(*) FILTER (WHERE coalesce(sim_exp,0)  >= 0.5) AS exp_ge_05,
  count(*) FILTER (WHERE coalesce(sim_orig,0) < 0.5 AND coalesce(sim_exp,0) >= 0.5) AS rescued_at_05,
  count(*) FILTER (WHERE coalesce(sim_exp,0) > coalesce(sim_orig,0)) AS improved,
  round(avg(coalesce(sim_exp,0) - coalesce(sim_orig,0))::numeric, 3) AS avg_gain
FROM r;

\echo --- 15 largest gains ---
SELECT name, expanded, round(sim_orig::numeric,2) AS sim_orig, round(sim_exp::numeric,2) AS sim_exp
FROM r ORDER BY coalesce(sim_exp,0) - coalesce(sim_orig,0) DESC LIMIT 15;
