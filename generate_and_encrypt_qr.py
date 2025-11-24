"""Generate encrypted QR codes from contact data (data-1763326601152.csv).

Each QR code contains encrypted contact information:
  - from_hash, to_hash, distance_meters, pos_id, detected_at, contact_id

When scanned and sent to /api/bracelet/scan?qr=<encrypted>, the backend will:
  1. Decrypt the payload
  2. Extract from_hash
  3. Query the database to find all contact rows with this from_hash
  4. Return the matching contact data

Usage:
  python generate_and_encrypt_qr.py

Outputs:
  - qr_codes/                     (PNG images, one per contact row)
  - contacts_db.json              (in-memory DB snapshot of all contacts from CSV)
  - bracelets_export.csv          (mapping: contact_id -> from_hash)
"""

import csv
import os
import io
import json
from datetime import datetime
from typing import Optional

import qrcode

from core.security import encrypt_data


INPUT_CSV = 'data-1763326601152.csv'
OUT_DIR = 'qr_codes'
OUT_CSV = 'bracelets_export.csv'
OUT_DB = 'contacts_db.json'


def generate_qr_from_encrypted(encrypted_payload: str) -> bytes:
    """Create a QR code PNG from encrypted payload string."""
    qr = qrcode.QRCode(version=1, error_correction=qrcode.constants.ERROR_CORRECT_H, box_size=10, border=4)
    qr.add_data(encrypted_payload)
    qr.make(fit=True)
    img = qr.make_image(fill_color="black", back_color="white")
    buf = io.BytesIO()
    img.save(buf, format='PNG')
    buf.seek(0)
    return buf.getvalue()


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


def process(input_csv: str = INPUT_CSV, out_dir: str = OUT_DIR, out_csv: str = OUT_CSV, out_db: str = OUT_DB) -> None:
    ensure_dir(out_dir)

    contacts = []  # Will store all rows from CSV
    qr_count = 0

    with open(input_csv, newline='', encoding='utf-8') as f_in, \
         open(out_csv, 'w', newline='', encoding='utf-8') as f_out_csv:

        reader = csv.DictReader(f_in)
        writer = csv.writer(f_out_csv)
        writer.writerow(['contact_id', 'from_hash', 'to_hash', 'distance_meters', 'pos_id', 'detected_at', 'qr_file'])

        for row in reader:
            contact_id = row.get('contact_id', '')
            from_hash = row.get('from_hash', '')
            to_hash = row.get('to_hash', '')
            distance_meters = row.get('distance_meters', '')
            pos_id = row.get('pos_id', '')
            detected_at = row.get('detected_at', '')

            # Create payload to encrypt (include all contact data)
            payload = {
                'contact_id': contact_id,
                'from_hash': from_hash,
                'to_hash': to_hash,
                'distance_meters': distance_meters,
                'pos_id': pos_id,
                'detected_at': detected_at
            }
            payload_json = json.dumps(payload)

            # Encrypt the payload
            encrypted = encrypt_data(payload_json)  # returns iv:ct text

            # Generate QR image and save it
            qr_png = generate_qr_from_encrypted(encrypted)
            qr_filename = f"{contact_id}.png"
            qr_path = os.path.join(out_dir, qr_filename)
            with open(qr_path, 'wb') as qf:
                qf.write(qr_png)

            # Write CSV export row
            writer.writerow([contact_id, from_hash, to_hash, distance_meters, pos_id, detected_at, qr_path])

            # Store in contacts list for JSON DB export
            contacts.append(payload)
            qr_count += 1

            print(f"[{qr_count}] Generated QR for contact {contact_id} (from_hash: {from_hash[:8]}...)")

    # Export contacts as JSON database snapshot
    with open(out_db, 'w', encoding='utf-8') as f_db:
        json.dump(contacts, f_db, indent=2)

    print('\nDone. Exports:')
    print(f'  - QR PNG images: {out_dir}/')
    print(f'  - In-memory DB snapshot: {out_db}')
    print(f'  - CSV export: {out_csv}')


if __name__ == '__main__':
    # Simple CLI fallback: run default
    if not os.path.exists(INPUT_CSV):
        print(f"Input CSV not found: {INPUT_CSV}. Run this script from repo root or pass a different path.")
    else:
        process()
