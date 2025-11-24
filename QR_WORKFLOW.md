# QR Code Scanning Workflow

## Overview
This document explains the complete flow for generating, scanning, and processing QR codes in the Epidemiological Detection System.

---

## Step 1: Backend Generates QR Codes

**Script**: `generate_and_encrypt_qr.py`

**Input**: `data-1763326601152.csv` (contact trace data)

**Process**:
1. Reads each row from the CSV (25 contacts)
2. For each contact, creates a JSON payload with all fields:
   ```json
   {
     "contact_id": "79",
     "from_hash": "60f3352d4c25...",
     "to_hash": "b45b876f54f0...",
     "distance_meters": "2.59",
     "pos_id": "1",
     "detected_at": "2025-11-16 19:59:56.687213"
   }
   ```
3. Encrypts the JSON using AES-CBC (`core/security.encrypt_data`)
4. Generates a PNG QR code containing the encrypted payload
5. Saves QR as `qr_codes/{contact_id}.png`

**Outputs**:
- `qr_codes/` — PNG images (one per contact, named by contact_id)
- `contacts_db.json` — JSON snapshot of all contacts for backend lookup
- `bracelets_export.csv` — CSV mapping of contact_id → from_hash

**Run**:
```powershell
& C:/Users/richd/Desktop/asma/fastapi-iot/.venv/Scripts/python.exe c:/Users/richd/Desktop/asma/Epidemiological-Detection-System/generate_and_encrypt_qr.py
```

---

## Step 2: Frontend Tester Scans QR

**Tool**: Any QR code scanner (web app, mobile app, camera)

**What happens**:
- Scanner reads the QR image
- Extracts the encrypted payload (looks like: `base64:base64`)
- Sends it to the backend API

---

## Step 3: Backend Receives and Processes QR

**Endpoint**: `GET /api/bracelet/scan?qr=<encrypted_payload>`

**Process**:
1. Receives encrypted payload from query parameter
2. Detects encryption mode:
   - If 3 parts (iv:ct:tag) → AES-GCM decryption
   - If 2 parts (iv:ct) → AES-CBC decryption
3. Decrypts to get JSON payload
4. Extracts `from_hash` from decrypted JSON
5. Loads `contacts_db.json` and searches for matching `from_hash`
6. Returns all contact data (to_hash, distance_meters, pos_id, detected_at, etc.)

**Example Request**:
```
GET /api/bracelet/scan?qr=base64encodediv:base64encryptedpayload
```

**Example Response (Success)**:
```json
{
  "auth": "success",
  "contact_data": {
    "contact_id": "79",
    "from_hash": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
    "to_hash": "b45b876f54f0618f0142c43592eee58bf7e3bed847ec89835ba9f5e7e2464bae",
    "distance_meters": "2.59",
    "pos_id": "1",
    "detected_at": "2025-11-16 19:59:56.687213"
  }
}
```

**Error Responses**:
- **400**: QR invalid or corrupted (decryption failed)
- **404**: Contact not found with the extracted `from_hash`

---

## Security Notes

1. **Encryption**: All QR payloads are encrypted with AES-256-CBC (or GCM if enabled)
2. **Secret Key**: Set via `AES_SECRET_KEY` environment variable (must be 16/24/32 bytes)
3. **Database**: `contacts_db.json` is loaded fresh each request (can be optimized with caching)
4. **TLS Required**: All API calls should use HTTPS in production

---

## Testing Locally

1. **Generate QR codes**:
   ```powershell
   python generate_and_encrypt_qr.py
   ```

2. **Start backend**:
   ```powershell
   uvicorn main:app --reload
   ```

3. **Simulate QR scan** (use any QR scanner to read the PNG files in `qr_codes/`, or manually test):
   ```bash
   # Example using curl (replace <encrypted> with actual encrypted payload from the PNG):
   curl "http://localhost:8000/api/bracelet/scan?qr=<encrypted>"
   ```

4. **View generated files**:
   - QR images: `qr_codes/79.png`, `qr_codes/78.png`, etc.
   - Database: `contacts_db.json`
   - CSV export: `bracelets_export.csv`

---

## Flow Diagram

```
┌─────────────────────┐
│   CSV Data          │
│ (25 contacts)       │
└──────────┬──────────┘
           │
           │ generate_and_encrypt_qr.py
           ▼
┌─────────────────────┐
│  Encrypt JSON       │
│  (AES-CBC)          │
└──────────┬──────────┘
           │
      ┌────┴────┐
      │          │
      ▼          ▼
   QR PNG    contacts_db.json
   Images    (JSON snapshot)
      │          │
      │          │ (Frontend sends encrypted payload)
      │          │
      └────┬─────┘
           │
           ▼ GET /api/bracelet/scan?qr=...
      ┌─────────────────┐
      │  Decrypt QR     │
      │  Extract from_hash
      │  Query contacts_db.json
      └────────┬────────┘
               │
               ▼
        Return Contact Data
```

---

## Next Steps

- **Testing**: Share `qr_codes/` folder with your frontend tester
- **Scanner Integration**: Connect a QR scanner to send requests to `/api/bracelet/scan`
- **Database Integration**: Replace `contacts_db.json` with a real database (PostgreSQL, MongoDB, etc.) if needed
- **Optimization**: Cache `contacts_db.json` or add indexing on `from_hash` for faster lookups
