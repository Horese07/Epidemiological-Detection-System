"""
Génère un QR code de test pour scanner avec un téléphone.
Ce script crée un QR code avec des données valides qui seront reconnues par le backend.
"""

import json
import os
import io
from datetime import datetime
import qrcode
from core.security import encrypt_data

# Données de test pour le QR code
TEST_CONTACT_DATA = {
    "contact_id": "TEST_001",
    "from_hash": "testuser1234567890123456789012345678901234567890123456789012345678",
    "to_hash": "testcontact1234567890123456789012345678901234567890123456789012345678",
    "distance_meters": "1.85",
    "pos_id": "ZONE_001",
    "detected_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S.%f")
}

def generate_test_qr():
    """Génère un QR code de test avec des données chiffrées."""
    
    print("🔧 Génération d'un QR code de test...")
    print(f"📋 Données de test: {TEST_CONTACT_DATA['contact_id']}")
    
    # Convertir les données en JSON
    payload_json = json.dumps(TEST_CONTACT_DATA, indent=2)
    print(f"\n📄 Payload JSON:")
    print(payload_json)
    
    # Chiffrer les données
    print("\n🔐 Chiffrement des données...")
    encrypted_payload = encrypt_data(payload_json)
    print(f"✅ Données chiffrées (premiers 100 caractères): {encrypted_payload[:100]}...")
    print(f"📏 Longueur totale: {len(encrypted_payload)} caractères")
    
    # Créer le QR code
    print("\n📱 Génération de l'image QR code...")
    qr = qrcode.QRCode(
        version=1,
        error_correction=qrcode.constants.ERROR_CORRECT_H,
        box_size=10,
        border=4,
    )
    qr.add_data(encrypted_payload)
    qr.make(fit=True)
    
    # Créer l'image
    img = qr.make_image(fill_color="black", back_color="white")
    
    # Sauvegarder l'image
    output_file = "qr_test_scannable.png"
    img.save(output_file)
    print(f"✅ QR code sauvegardé: {output_file}")
    
    # Ajouter au contacts_db.json pour que le backend le reconnaisse
    contacts_db_file = 'contacts_db.json'
    contacts = []
    
    if os.path.exists(contacts_db_file):
        with open(contacts_db_file, 'r', encoding='utf-8') as f:
            contacts = json.load(f)
    
    # Vérifier si le contact existe déjà
    existing = False
    for i, contact in enumerate(contacts):
        if contact.get('from_hash') == TEST_CONTACT_DATA['from_hash']:
            contacts[i] = TEST_CONTACT_DATA
            existing = True
            break
    
    if not existing:
        contacts.append(TEST_CONTACT_DATA)
    
    # Sauvegarder la base de données
    with open(contacts_db_file, 'w', encoding='utf-8') as f:
        json.dump(contacts, f, indent=2, ensure_ascii=False)
    
    print(f"✅ Contact ajouté à {contacts_db_file}")
    print(f"   Total de contacts: {len(contacts)}")
    
    # Afficher les informations de test
    print("\n" + "="*70)
    print("✅ QR CODE DE TEST GÉNÉRÉ AVEC SUCCÈS!")
    print("="*70)
    print(f"\n📁 Fichier QR code: {output_file}")
    print(f"📋 Contact ID: {TEST_CONTACT_DATA['contact_id']}")
    print(f"🔑 From Hash: {TEST_CONTACT_DATA['from_hash'][:16]}...")
    print(f"\n📱 Pour tester:")
    print("   1. Ouvrez le fichier 'qr_test_scannable.png' sur votre ordinateur")
    print("   2. Scannez-le avec votre téléphone")
    print("   3. L'application devrait détecter le QR code")
    print("   4. Le backend reconnaîtra les données")
    print("\n🔗 URL API de test:")
    print(f"   http://localhost:8000/api/bracelet/scan?qr=<contenu_scanné>")
    print("\n📝 Note: Le contenu du QR code est chiffré, donc vous verrez")
    print("   quelque chose comme: base64iv:base64encryptedpayload")
    print("="*70)
    
    return output_file, encrypted_payload

if __name__ == '__main__':
    try:
        generate_test_qr()
    except Exception as e:
        print(f"❌ Erreur: {e}")
        import traceback
        traceback.print_exc()

