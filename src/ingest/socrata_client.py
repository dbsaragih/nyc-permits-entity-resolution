"""Generic Socrata (SODA API) client: paginated fetch with retries.

Works for any Socrata domain/dataset (NYC Open Data, data.ny.gov, etc.).
"""
import os
import time
from typing import Iterator

import requests
from dotenv import load_dotenv

load_dotenv()

DEFAULT_PAGE_SIZE = 50_000
DEFAULT_TIMEOUT_S = 120
DEFAULT_MAX_RETRIES = 5


def fetch_all(
    domain: str,
    dataset_id: str,
    page_size: int = DEFAULT_PAGE_SIZE,
    timeout_s: int = DEFAULT_TIMEOUT_S,
    max_retries: int = DEFAULT_MAX_RETRIES,
    where: str | None = None,
) -> Iterator[list[dict]]:
    """Yield successive pages (lists of row dicts) from a Socrata dataset.

    Uses $limit / $offset pagination. Retries transient errors (5xx, timeouts,
    connection errors) with exponential backoff. Raises on repeated failure.
    """
    url = f"https://{domain}/resource/{dataset_id}.json"
    token = os.getenv("SOCRATA_APP_TOKEN") or None
    headers = {"X-App-Token": token} if token else {}

    offset = 0
    while True:
        params = {"$limit": page_size, "$offset": offset, "$order": ":id"}
        if where:
            params["$where"] = where

        page = _get_with_retries(url, params, headers, timeout_s, max_retries)
        if not page:
            return
        yield page
        offset += len(page)
        if len(page) < page_size:
            return  # last page was partial -> no more data


def _get_with_retries(url, params, headers, timeout_s, max_retries) -> list[dict]:
    last_error: Exception | None = None
    for attempt in range(1, max_retries + 1):
        try:
            resp = requests.get(url, params=params, headers=headers, timeout=timeout_s)
            if resp.status_code == 200:
                return resp.json()
            if resp.status_code in (429, 500, 502, 503, 504):
                last_error = RuntimeError(f"HTTP {resp.status_code}: {resp.text[:200]}")
            else:
                resp.raise_for_status()
        except (requests.ConnectionError, requests.Timeout) as exc:
            last_error = exc

        sleep_s = min(2 ** attempt, 30)
        print(f"  retry {attempt}/{max_retries} after {sleep_s}s ({last_error})")
        time.sleep(sleep_s)

    raise RuntimeError(f"Failed after {max_retries} retries: {last_error}")