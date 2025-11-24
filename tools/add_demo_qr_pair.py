"""
Append a deterministic patient/contact pair into contacts_db.json
and generate matching encrypted QR codes.

Usage:
    cd backend/api/Epidemiological-Detection-System-fastapi
    python tools/add_demo_qr_pair.py

Generated PNGs are placed in documentation/qrcodes_demo/.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import List, Dict

import qrcode

ROOT = Path(__file__).resolve().parents[1]
import sys

sys.path.append(str(ROOT))

from core.security import encrypt_data_gcm  # noqa: E402

CONTACTS_DB = ROOT / "contacts_db.json"
OUTPUT_DIR = ROOT.parents[2] / "documentation" / "qrcodes_demo"

PATIENT_UUID = "ef6a2e4c63a62ecfeb7439b513e3f88123f6e3fe96feb0cbcb6836b10a22d1b5"
CONTACT_UUID = "1eed1c18f35b9f212f28347198875ca8da9a8b05ff4a5f5eaa1af718f4a5b996"
DETECTED_AT = "2025-11-21T08:26:42.192583+01:00"
ZONE_ID = 5

DEMO_ENTRIES: List[Dict[str, str]] = [
    {
        "contact_id": "demo_patient_existing",
        "from_hash": PATIENT_UUID,
        "to_hash": CONTACT_UUID,
        "distance_meters": 1.6,
        "pos_id": ZONE_ID,
        "detected_at": DETECTED_AT,
    },
    {
        "contact_id": "demo_contact_existing",
        "from_hash": CONTACT_UUID,
        "to_hash": PATIENT_UUID,
        "distance_meters": 1.8,
        "pos_id": ZONE_ID,
        "detected_at": DETECTED_AT,
    },
]


def load_contacts() -> List[Dict]:
    if not CONTACTS_DB.exists():
        return []
    return json.loads(CONTACTS_DB.read_text(encoding="utf-8"))


def save_contacts(data: List[Dict]) -> None:
    CONTACTS_DB.write_text(json.dumps(data, indent=2), encoding="utf-8")


def generate_qr(encrypted_payload: str, filename: str) -> Path:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    img = qrcode.make(encrypted_payload)
    out_path = OUTPUT_DIR / filename
    img.save(out_path)
    return out_path


def main():
    contacts = load_contacts()

    # Remove previous demo entries by contact_id to avoid duplicates
    demo_contact_ids = {entry["contact_id"] for entry in DEMO_ENTRIES}
    contacts = [c for c in contacts if c.get("contact_id") not in demo_contact_ids]

    print(f"📄 Contacts before insert: {len(contacts)}")

    png_paths = []
    for entry in DEMO_ENTRIES:
        contacts.append(entry)
        payload_json = json.dumps(entry)
        encrypted = encrypt_data_gcm(payload_json)
        filename = f"{entry['contact_id']}.png"
        out_path = generate_qr(encrypted, filename)
        png_paths.append((entry["contact_id"], out_path, encrypted))
        print(f"✅ Added {entry['contact_id']} (hash={entry['from_hash'][:12]}...)")

    save_contacts(contacts)
    print(f"📄 Contacts after insert: {len(contacts)}")

    print("\nGenerated QR codes:")
    for cid, path, payload in png_paths:
        print(f"  - {cid}: {path}")
        print(f"    Encrypted payload: {payload}")


if __name__ == "__main__":
    main()

