"""Stage 0 smoke test: confirm DB connection, extensions and schemas."""
from sqlalchemy import text

from src.db import get_engine

REQUIRED_EXTENSIONS = {"postgis", "pg_trgm", "fuzzystrmatch"}
REQUIRED_SCHEMAS = {"raw", "staging", "matching", "mart"}


def main() -> None:
    with get_engine().connect() as conn:
        pg_version = conn.execute(text("SHOW server_version")).scalar()
        extensions = {r[0] for r in conn.execute(text("SELECT extname FROM pg_extension"))}
        schemas = {r[0] for r in conn.execute(text("SELECT schema_name FROM information_schema.schemata"))}
        postgis = conn.execute(text("SELECT postgis_lib_version()")).scalar() if "postgis" in extensions else None

    print(f"PostgreSQL : {pg_version}")
    print(f"PostGIS    : {postgis}")
    missing_ext = REQUIRED_EXTENSIONS - extensions
    missing_sch = REQUIRED_SCHEMAS - schemas
    print(f"Extensions : {'OK' if not missing_ext else f'MISSING {sorted(missing_ext)}'}")
    print(f"Schemas    : {'OK' if not missing_sch else f'MISSING {sorted(missing_sch)}'}")
    if missing_ext or missing_sch:
        raise SystemExit(1)


if __name__ == "__main__":
    main()