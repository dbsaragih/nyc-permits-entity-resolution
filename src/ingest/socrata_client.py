"""Generic Socrata (SODA API) client: keyset-paginated fetch with retries.

Uses :id as a stable cursor instead of $offset, so pagination stays correct
even if the underlying dataset is updated while a fetch is in progress
(offset-based pagination on a mutating dataset can skip or duplicate rows).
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

    Uses keyset pagination on the internal :id column (always included in
    the select), ordered ascending, with $where narrowing to rows after the
    last-seen :id. This is safe against concurrent writes to the source
    dataset, unlike $limit/$offset pagination.
    """
    url = f"https://{domain}/resource/{dataset_id}.json"
    token = os.getenv("SOCRATA_APP_TOKEN") or None
    headers = {"X-App-Token": token} if token else {}

    last_id: str | None = None
    while True:
        id_filter = f":id > '{last_id}'" if last_id else None
        combined_where = " AND ".join(w for w in (where, id_filter) if w)

        params = {"$limit": page_size, "$order": ":id", "$select": "*, :id"}
        if combined_where:
            params["$where"] = combined_where

        page = _get_with_retries(url, params, headers, timeout_s, max_retries)
        if not page:
            return

        yield page
        last_id = page[-1][":id"]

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