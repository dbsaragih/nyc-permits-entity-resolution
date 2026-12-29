"""Address normalization — mirrors sql/20_staging/000_normalize_functions.sql."""
import re

ADDRESS_ABBREV = {
    r"\bSTREET\b": "ST",
    r"\bAVENUE\b": "AVE",
    r"\bBOULEVARD\b": "BLVD",
    r"\bROAD\b": "RD",
    r"\bPLACE\b": "PL",
    r"\bDRIVE\b": "DR",
}


def normalize_address(addr: str | None) -> str:
    """Upper-case and standardize common street-type abbreviations."""
    if not addr:
        return ""
    result = addr.upper().strip()
    for pattern, repl in ADDRESS_ABBREV.items():
        result = re.sub(pattern, repl, result)
    result = re.sub(r"\s+", " ", result).strip()
    return result