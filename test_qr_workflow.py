"""
Simple test script to verify QR generation and decryption flow.
Run this to test the end-to-end workflow without needing a real QR scanner.
"""

import json
import os
import sys

# Add repo root to path
sys.path.insert(0, os.path.dirname(__file__))

from core.security import encrypt_data, decrypt_data

# Load the generated contacts database
CONTACTS_DB_PATH = 'contacts_db.json'

def test_encryption_decryption():
    """Test basic encryption/decryption."""
    print("=" * 60)
    print("TEST 1: Encryption/Decryption")
    print("=" * 60)
    
    test_payload = {"contact_id": "79", "from_hash": "abc123"}
    test_json = json.dumps(test_payload)
    
    print(f"Original JSON: {test_json}")
    
    # Encrypt
    encrypted = encrypt_data(test_json)
    print(f"Encrypted (iv:ct): {encrypted[:50]}...")
    
    # Decrypt
    decrypted = decrypt_data(encrypted)
    print(f"Decrypted JSON: {decrypted}")
    
    # Verify
    assert decrypted == test_json, "Encryption/decryption failed!"
    print("✓ Encryption/Decryption successful!\n")


def test_qr_generation():
    """Test QR code generation from generated script."""
    print("=" * 60)
    print("TEST 2: QR Generation")
    print("=" * 60)
    
    qr_dir = 'qr_codes'
    if not os.path.exists(qr_dir):
        print(f"❌ QR directory not found: {qr_dir}")
        print("Run: python generate_and_encrypt_qr.py")
        return
    
    qr_files = [f for f in os.listdir(qr_dir) if f.endswith('.png')]
    print(f"Found {len(qr_files)} QR images in {qr_dir}/")
    if qr_files:
        print(f"Sample files: {qr_files[:3]}")
        print("✓ QR generation successful!\n")
    else:
        print("❌ No QR files found\n")


def test_database_lookup():
    """Test database lookup by from_hash."""
    print("=" * 60)
    print("TEST 3: Database Lookup by from_hash")
    print("=" * 60)
    
    if not os.path.exists(CONTACTS_DB_PATH):
        print(f"❌ Database not found: {CONTACTS_DB_PATH}")
        print("Run: python generate_and_encrypt_qr.py")
        return
    
    with open(CONTACTS_DB_PATH, 'r', encoding='utf-8') as f:
        contacts = json.load(f)
    
    print(f"Total contacts in database: {len(contacts)}")
    
    if contacts:
        # Test with first contact
        test_contact = contacts[0]
        from_hash = test_contact['from_hash']
        contact_id = test_contact['contact_id']
        
        print(f"\nTest lookup for contact_id={contact_id}")
        print(f"  from_hash: {from_hash[:16]}...")
        
        # Find by from_hash
        found = None
        for contact in contacts:
            if contact.get('from_hash') == from_hash:
                found = contact
                break
        
        if found:
            print(f"✓ Found contact by from_hash:")
            print(f"  - to_hash: {found['to_hash'][:16]}...")
            print(f"  - distance_meters: {found['distance_meters']}")
            print(f"  - detected_at: {found['detected_at']}\n")
        else:
            print("❌ Contact not found\n")


def test_api_simulation():
    """Simulate what the API endpoint will do."""
    print("=" * 60)
    print("TEST 4: API Endpoint Simulation")
    print("=" * 60)
    
    if not os.path.exists(CONTACTS_DB_PATH):
        print(f"❌ Database not found: {CONTACTS_DB_PATH}")
        return
    
    with open(CONTACTS_DB_PATH, 'r', encoding='utf-8') as f:
        contacts = json.load(f)
    
    if not contacts:
        print("❌ No contacts in database")
        return
    
    # Simulate scanning first contact
    test_contact = contacts[0]
    payload_json = json.dumps(test_contact)
    
    print(f"Simulating QR scan for contact {test_contact['contact_id']}...")
    
    # Encrypt (as if QR contains this)
    encrypted = encrypt_data(payload_json)
    print(f"Encrypted payload: {encrypted[:60]}...\n")
    
    # Simulate API receiving encrypted query parameter
    print("API Endpoint: GET /api/bracelet/scan?qr=<encrypted>")
    print(f"Query param (first 60 chars): {encrypted[:60]}...\n")
    
    # Decrypt (as API would do)
    try:
        decrypted = decrypt_data(encrypted)
        payload = json.loads(decrypted)
        from_hash = payload.get('from_hash')
        
        # Lookup in database
        found_contact = None
        for contact in contacts:
            if contact.get('from_hash') == from_hash:
                found_contact = contact
                break
        
        if found_contact:
            print("API Response (200 OK):")
            print(json.dumps({
                "auth": "success",
                "contact_data": found_contact
            }, indent=2))
            print("\n✓ API simulation successful!\n")
        else:
            print(f"❌ API would return 404 (from_hash not found)\n")
            
    except Exception as e:
        print(f"❌ Decryption failed: {e}\n")


if __name__ == '__main__':
    print("\n" + "=" * 60)
    print("QR CODE WORKFLOW TEST SUITE")
    print("=" * 60 + "\n")
    
    test_encryption_decryption()
    test_qr_generation()
    test_database_lookup()
    test_api_simulation()
    
    print("=" * 60)
    print("Tests complete!")
    print("=" * 60)
