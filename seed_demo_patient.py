"""
Petite routine pour injecter un scénario de test complet :
- 1 patient "user_demo_patient" marked positif
- 1 contact "user_infecte_contact" avec visites de zones, mesures & risques

Usage :
    cd backend/api/Epidemiological-Detection-System-fastapi
    python seed_demo_patient.py

Le script affiche les UUID (contenu des QR codes) à la fin.
"""

from __future__ import annotations

import hashlib
import random
from datetime import datetime, timedelta

import psycopg2
from psycopg2.extras import RealDictCursor

DB_CONFIG = {
    "host": "localhost",
    "database": "esp32",
    "user": "espuser",
    "password": "N-xa2lah18",
    "port": 5432,
}

PATIENT_NAME = "user_demo_patient"
CONTACT_NAME = "user_infecte_contact"
PATIENT_UUID = hashlib.sha256(PATIENT_NAME.encode()).hexdigest()
CONTACT_UUID = hashlib.sha256(CONTACT_NAME.encode()).hexdigest()

ZONES = [
    ("Hall Central", "Entrée principale"),
    ("Laboratoire Bio", "Bâtiment B2"),
]


def upsert_zones(cur) -> dict[str, int]:
    zone_ids: dict[str, int] = {}
    for nom, emplacement in ZONES:
        cur.execute(
            """
            INSERT INTO zones (nom, emplacement)
            VALUES (%s, %s)
            ON CONFLICT (nom) DO UPDATE SET emplacement = EXCLUDED.emplacement
            RETURNING zone_id;
            """,
            (nom, emplacement),
        )
        zone_ids[nom] = cur.fetchone()[0]
    return zone_ids


def insert_measures(cur, zone_id: int):
    now = datetime.utcnow()
    for i in range(20):
        ts = now - timedelta(minutes=3 * i)
        cur.execute(
            """
            INSERT INTO mesures (zone_id, temp, humi, co2, pm25, ts)
            VALUES (%s, %s, %s, %s, %s, %s);
            """,
            (
                zone_id,
                round(22 + random.uniform(-1.5, 1.5), 2),
                round(55 + random.uniform(-8, 8), 2),
                int(550 + random.uniform(-80, 120)),
                round(12 + random.uniform(-5, 10), 2),
                ts,
            ),
        )


def insert_contacts(cur, zone_ids: dict[str, int]):
    now = datetime.utcnow()
    entries = []
    for day in range(2):
        base = now - timedelta(days=day)
        # patient visite deux zones avec le même contact
        for idx, zone_name in enumerate(ZONES):
            zone_id = zone_ids[zone_name[0]]
            for j in range(3):
                ts = base - timedelta(hours=idx, minutes=j * 5)
                entries.append(
                    (
                        PATIENT_UUID,
                        CONTACT_UUID,
                        zone_id,
                        ts,
                        round(0.8 + random.uniform(-0.2, 0.4), 2),
                        random.randint(-75, -55),
                    )
                )
    for row in entries:
        cur.execute(
            """
            INSERT INTO contacts (uuid_from, uuid_to, zone_id, ts, distance_m, rssi)
            VALUES (%s, %s, %s, %s, %s, %s)
            ON CONFLICT DO NOTHING;
            """,
            row,
        )


def ensure_positive_patient(cur, admin_id: str):
    cur.execute(
        """
        INSERT INTO patients_positifs (uuid_bracelet, maladie, statut, admin_id, notes, date_detection)
        VALUES (%s, %s, %s, %s, %s, %s)
        ON CONFLICT (uuid_bracelet) DO UPDATE
        SET maladie = EXCLUDED.maladie,
            statut = EXCLUDED.statut,
            notes = EXCLUDED.notes,
            admin_id = EXCLUDED.admin_id,
            date_detection = EXCLUDED.date_detection;
        """,
        (
            PATIENT_UUID,
            "COVID-19",
            "actif",
            admin_id,
            "Cas de démonstration généré depuis seed_demo_patient.py",
            datetime.utcnow(),
        ),
    )


def ensure_contact_risk(cur, admin_id: str, zone_id: int):
    cur.execute(
        """
        INSERT INTO contacts_risque (
            uuid_bracelet, patient_source_uuid, niveau_risque, score_risque,
            date_contact, duree_contact_minutes, distance_moyenne, zone_id, statut, admin_id
        )
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, 'en_attente', %s)
        ON CONFLICT DO NOTHING;
        """,
        (
            CONTACT_UUID,
            PATIENT_UUID,
            "eleve",
            78,
            datetime.utcnow() - timedelta(hours=4),
            18,
            0.9,
            zone_id,
            admin_id,
        ),
    )


def main():
    print("🔧 Insertion du scénario user_demo / user_infecte ...")
    with psycopg2.connect(**DB_CONFIG) as conn:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SET search_path TO esp32, public;")
            zone_ids = upsert_zones(cur)
            for zid in zone_ids.values():
                insert_measures(cur, zid)
            insert_contacts(cur, zone_ids)
            ensure_positive_patient(cur, "ADMIN_DEMO")
            ensure_contact_risk(cur, "ADMIN_DEMO", zone_ids[ZONES[0][0]])
        conn.commit()

    print("\n✅ Démo injectée avec succès !")
    print("   Patient (à scanner côté admin) :")
    print(f"      Nom logique : {PATIENT_NAME}")
    print(f"      UUID / contenu du QR : {PATIENT_UUID}")
    print("   Contact à risque (se connecte en tant qu'utilisateur) :")
    print(f"      Nom logique : {CONTACT_NAME}")
    print(f"      UUID / contenu du QR : {CONTACT_UUID}")
    print("\nGénérez deux QR codes avec ces chaînes hexadécimales pour tester :")
    print("   • QR patient positif  →  " + PATIENT_UUID[:32] + "...")
    print("   • QR utilisateur à notifier →  " + CONTACT_UUID[:32] + "...")


if __name__ == "__main__":
    main()


