-- Stage 7: reusable normalization functions for business names and addresses

CREATE OR REPLACE FUNCTION staging.normalize_business_name(input TEXT)
RETURNS TEXT AS $$
DECLARE
    result TEXT;
BEGIN
    result := upper(trim(coalesce(input, '')));
    result := regexp_replace(result, '[.,''"]', '', 'g');
    result := regexp_replace(result, '\s*&\s*', ' AND ', 'g');
    result := regexp_replace(result, '^THE\s+', '', 'g');
    result := regexp_replace(result, '\s+', ' ', 'g');
    RETURN trim(result);
END;
$$ LANGUAGE plpgsql IMMUTABLE;

COMMENT ON FUNCTION staging.normalize_business_name IS
    'Upper-case, strip punctuation, standardize &/AND, drop leading THE, collapse spaces.';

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