"""Database connection helpers. Credentials come from .env (never hard-coded)."""
import os

import psycopg
from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.engine import URL, Engine

load_dotenv()


def get_engine() -> Engine:
    """Return a SQLAlchemy engine (psycopg 3 driver) for ordinary queries."""
    url = URL.create(
        drivername="postgresql+psycopg",
        username=os.environ["PGUSER"],
        password=os.environ["PGPASSWORD"],
        host=os.getenv("PGHOST", "localhost"),
        port=int(os.getenv("PGPORT", "5432")),
        database=os.getenv("PGDATABASE", "permits_er"),
    )
    return create_engine(url)


def get_connection() -> psycopg.Connection:
    """Return a raw psycopg3 connection, for COPY and other low-level operations."""
    return psycopg.connect(
        host=os.getenv("PGHOST", "localhost"),
        port=int(os.getenv("PGPORT", "5432")),
        dbname=os.getenv("PGDATABASE", "permits_er"),
        user=os.environ["PGUSER"],
        password=os.environ["PGPASSWORD"],
    )