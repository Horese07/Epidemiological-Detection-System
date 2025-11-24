import json
from pathlib import Path

import psycopg2
from psycopg2.extras import RealDictCursor

DB_CONFIG = {
    "host": "localhost",
    "database": "esp32",
    "user": "espuser",
    "password": "N-xa2lah18",
    "port": 5432,
}


def main():
    with psycopg2.connect(**DB_CONFIG) as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SET search_path TO esp32, public;")
            cur.execute(
                """
                SELECT
                    uuid_from,
                    uuid_to,
                    COUNT(*) AS interactions,
                    MIN(ts) AS first_ts,
                    MAX(ts) AS last_ts
                FROM contacts
                WHERE uuid_from IS NOT NULL
                  AND uuid_to IS NOT NULL
                GROUP BY uuid_from, uuid_to
                ORDER BY interactions DESC
                LIMIT 20;
                """
            )
            rows = cur.fetchall()

    output_path = Path("contact_pairs.json")
    output_path.write_text(json.dumps(rows, indent=2, default=str), encoding="utf-8")
    print(f"Saved {len(rows)} pairs to {output_path.resolve()}")


if __name__ == "__main__":
    main()

