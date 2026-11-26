"""Database connection helper. Credentials come from .env (never hard-coded)."""
import os

from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.engine import URL, Engine

load_dotenv()


def get_engine() -> Engine:
    """Return a SQLAlchemy engine for the project database (psycopg 3 driver)."""
    url = URL.create(
        drivername="postgresql+psycopg",
        username=os.environ["PGUSER"],
        password=os.environ["PGPASSWORD"],
        host=os.getenv("PGHOST", "localhost"),
        port=int(os.getenv("PGPORT", "5432")),
        database=os.getenv("PGDATABASE", "permits_er"),
    )
    return create_engine(url)