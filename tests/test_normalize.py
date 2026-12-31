"""Unit tests for normalization rules — must mirror the SQL functions exactly."""
from src.normalize.address import normalize_address
from src.normalize.business_name import normalize_business_name, strip_legal_suffix


def test_normalize_business_name_basic():
    assert normalize_business_name("Abc Construction, Inc.") == "ABC CONSTRUCTION INC"


def test_normalize_business_name_ampersand():
    assert normalize_business_name("A & B Corp") == "A AND B CORP"


def test_normalize_business_name_the_prefix():
    assert normalize_business_name("The ABC Group") == "ABC GROUP"


def test_normalize_business_name_empty():
    assert normalize_business_name(None) == ""
    assert normalize_business_name("") == ""


def test_strip_legal_suffix():
    assert strip_legal_suffix("ABC CONSTRUCTION INC") == "ABC CONSTRUCTION"
    assert strip_legal_suffix("ABC TRADING LLC") == "ABC TRADING"
    assert strip_legal_suffix("NO SUFFIX HERE") == "NO SUFFIX HERE"


def test_normalize_address_basic():
    assert normalize_address("123 Main Street") == "123 MAIN ST"
    assert normalize_address("456 Park Avenue") == "456 PARK AVE"


def test_normalize_address_empty():
    assert normalize_address(None) == ""

def test_normalize_business_name_hyphen_variants_agree():
    assert normalize_business_name("GEM-QUALITY CORPORATION") == normalize_business_name(
        "GEM - QUALITY CORPORATION"
    )


def test_normalize_business_name_parentheses():
    assert normalize_business_name("LENDLEASE(US)CONSTRUCTION") == "LENDLEASE US CONSTRUCTION"
    assert normalize_business_name("LENDLEASE (US) CONSTRUCTION INC") == "LENDLEASE US CONSTRUCTION INC"


def test_normalize_business_name_trailing_asterisk():
    assert normalize_business_name("BROOKLYN CONSTRUCTION GR*") == "BROOKLYN CONSTRUCTION GR"


def test_normalize_business_name_slash():
    assert normalize_business_name("ABC/DEF CORP") == "ABC DEF CORP"
