-- Stage 7 (rev. 2): reusable normalization functions for business names and addresses.
-- Rev. 2: punctuation such as hyphens, slashes and parentheses becomes a space, so that
-- "GEM-QUALITY CORP" and "GEM - QUALITY CORP" normalize to the same string.

CREATE OR REPLACE FUNCTION staging.normalize_business_name(input TEXT)
RETURNS TEXT AS $$
DECLARE
    result TEXT;
    punct CONSTANT TEXT := '-/\()[]{}*#@!?:;_+=<>|~^%$`';
BEGIN
    result := upper(trim(coalesce(input, '')));
    result := regexp_replace(result, '[.,''"]', '', 'g');
    result := regexp_replace(result, '\s*&\s*', ' AND ', 'g');
    result := translate(result, punct, repeat(' ', length(punct)));
    result := regexp_replace(result, '^THE\s+', '', 'g');
    result := regexp_replace(result, '\s+', ' ', 'g');
    RETURN trim(result);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION staging.normalize_business_name IS
    'Upper-case, strip . , quotes, standardize &/AND, other punctuation -> space, drop leading THE, collapse spaces.';

CREATE OR REPLACE FUNCTION staging.is_placeholder_name(name_norm TEXT)
RETURNS BOOLEAN AS $$
    SELECT coalesce(name_norm, '') = ''
        OR name_norm IN ('N A', 'NA', 'NONE', 'OWNER', 'OWNERS REP', 'SELF');
$$ LANGUAGE sql IMMUTABLE;

COMMENT ON FUNCTION staging.is_placeholder_name IS
    'True for blank or placeholder business names found in Stage 6 profiling (applied to NORMALIZED names).';

CREATE OR REPLACE FUNCTION staging.strip_legal_suffix(input TEXT)
RETURNS TEXT AS $$
BEGIN
    RETURN trim(regexp_replace(input, '\s+(INC|LLC|CORP|CORPORATION|CO|LTD|LP|PC|PLLC)$', '', 'g'));
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION staging.strip_legal_suffix IS
    'Removes trailing legal-entity suffix (INC, LLC, CORP, etc.) for an additional matching signal.';

CREATE OR REPLACE FUNCTION staging.normalize_address(input TEXT)
RETURNS TEXT AS $$
DECLARE
    result TEXT;
BEGIN
    result := upper(trim(coalesce(input, '')));
    result := regexp_replace(result, '\mSTREET\M', 'ST', 'g');
    result := regexp_replace(result, '\mAVENUE\M', 'AVE', 'g');
    result := regexp_replace(result, '\mBOULEVARD\M', 'BLVD', 'g');
    result := regexp_replace(result, '\mROAD\M', 'RD', 'g');
    result := regexp_replace(result, '\mPLACE\M', 'PL', 'g');
    result := regexp_replace(result, '\mDRIVE\M', 'DR', 'g');
    result := regexp_replace(result, '\s+', ' ', 'g');
    RETURN trim(result);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION staging.normalize_address IS
    'Upper-case and standardize common street-type abbreviations.';
