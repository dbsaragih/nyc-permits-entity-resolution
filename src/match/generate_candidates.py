"""Stage 8: name-level candidate generation with pg_trgm (resumable)."""
import argparse
import time

from src.db import get_connection

K = 50
TIER_THRESHOLD = {1: 0.5, 2: 0.4}

INSERT_SQL = """
INSERT INTO matching.name_candidates
  (target, name_norm, query_variant, tier, dos_id, trgm_score, rank_in_name)
SELECT %(target)s::text, %(name)s::text, %(variant)s::text, %(tier)s::smallint,
       t.dos_id, t.sim, row_number() OVER (ORDER BY t.sim DESC, t.dos_id)::int
FROM (
  SELECT r.dos_id, similarity(r.current_entity_name_norm, %(q)s::text) AS sim
  FROM staging.registry r
  WHERE r.current_entity_name_norm %% %(q)s::text
  ORDER BY sim DESC, r.dos_id
  LIMIT %(k)s::int
) t
"""

TIER1_NAMES = """
SELECT n.target, n.name_norm, n.expanded FROM matching.names_to_match n
WHERE NOT EXISTS (SELECT 1 FROM matching.name_progress p
                  WHERE p.target = n.target AND p.name_norm = n.name_norm AND p.tier = 1)
ORDER BY md5(n.target || n.name_norm)
"""

TIER2_NAMES = """
SELECT n.target, n.name_norm, n.expanded
FROM matching.name_progress p1
JOIN matching.names_to_match n ON n.target = p1.target AND n.name_norm = p1.name_norm
WHERE p1.tier = 1 AND p1.candidates_found = 0
  AND NOT EXISTS (SELECT 1 FROM matching.name_progress p2
                  WHERE p2.target = p1.target AND p2.name_norm = p1.name_norm AND p2.tier = 2)
ORDER BY md5(n.target || n.name_norm)
"""


def run_tier(conn, tier, names, log_every=200):
    cur = conn.cursor()
    cur.execute("SELECT set_config('pg_trgm.similarity_threshold', %s, false)",
                (str(TIER_THRESHOLD[tier]),))
    total, start = len(names), time.time()
    print(f"[tier {tier}] threshold {TIER_THRESHOLD[tier]}, {total} names", flush=True)
    for i, (target, name, expanded) in enumerate(names, 1):
        variants = [("original", name)]
        if expanded != name:
            variants.append(("expanded", expanded))
        found = 0
        for variant, q in variants:
            cur.execute(INSERT_SQL, dict(target=target, name=name, variant=variant,
                                         tier=tier, q=q, k=K))
            found += cur.rowcount
        cur.execute("""INSERT INTO matching.name_progress
                       (target, name_norm, tier, candidates_found)
                       VALUES (%s, %s, %s, %s)""", (target, name, tier, found))
        if i % log_every == 0 or i == total:
            conn.commit()
            el = time.time() - start
            eta = el / i * (total - i)
            print(f"[tier {tier}] {i}/{total} done, {el/60:.1f} min elapsed, "
                  f"~{eta/60:.1f} min left", flush=True)
    conn.commit()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--limit", type=int, default=None,
                    help="process only N names per tier (pseudo-random, for testing)")
    args = ap.parse_args()
    conn = get_connection()
    cur = conn.cursor()
    for tier, sql in ((1, TIER1_NAMES), (2, TIER2_NAMES)):
        cur.execute(sql)
        names = cur.fetchall()
        if args.limit:
            names = names[:args.limit]
        if names:
            run_tier(conn, tier, names)
        else:
            print(f"[tier {tier}] nothing to do", flush=True)
    conn.close()


if __name__ == "__main__":
    main()
