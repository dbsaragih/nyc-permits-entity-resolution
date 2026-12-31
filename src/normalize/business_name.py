"""Business-name normalization — mirrors sql/20_staging/000_normalize_functions.sql
so Python-side matching logic (Stage 8-9) stays consistent with the staging SQL."""
import re

LEGAL_SUFFIX_PATTERN = re.compile(r"\s+(INC|LLC|CORP|CORPORATION|CO|LTD|LP|PC|PLLC)$")

# Punctuation that becomes a space (must match the `punct` list in the SQL function).
_PUNCT_TO_SPACE = str.maketrans({c: " " for c in "-/\\()[]{}*#@!?:;_+=<>|~^%$`"})


def normalize_business_name(name: str | None) -> str:
    """Upper-case, strip . , quotes, standardize &/AND, other punctuation -> space,
    drop leading THE, collapse spaces."""
    if not name:
        return ""
    result = name.upper().strip()
    result = re.sub(r"[.,'\"]", "", result)
    result = re.sub(r"\s*&\s*", " AND ", result)
    result = result.translate(_PUNCT_TO_SPACE)
    result = re.sub(r"^THE\s+", "", result)
    result = re.sub(r"\s+", " ", result).strip()
    return result


def strip_legal_suffix(name: str) -> str:
    """Remove a trailing legal-entity suffix (INC, LLC, CORP, etc.)."""
    return LEGAL_SUFFIX_PATTERN.sub("", name).strip()
