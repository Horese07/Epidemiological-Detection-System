"""
Génère un QR code unique pour l'admin.
Ce QR code permet d'identifier automatiquement un admin dans l'application.
"""

import json
import os
from datetime import datetime
import qrcode
from core.security import encrypt_data_gcm

# Données de l'admin
ADMIN_DATA = {
    "role": "admin",
    "admin_id": "ADMIN_001",
    "name": "Admin Principal",
    "created_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S.%f"),
    "permissions": [
        "scan_patient",
        "view_contacts",
        "generate_alert",
        "send_notifications"
    ]
}

ADMIN_QR_PATH = 'admin_qr_code.png'
ADMIN_DB_PATH = 'admin_db.json'

def generate_admin_qr():
    """Génère un QR code unique pour l'admin."""
    print("🔧 Génération d'un QR code admin...")
    print(f"📋 Données admin: {ADMIN_DATA['admin_id']}")
    
    # Créer le payload JSON
    payload_json = json.dumps(ADMIN_DATA, indent=2)
    print("\n📄 Payload JSON:")
    print(payload_json)
    
    # Chiffrer les données
    print("\n🔐 Chiffrement des données...")
    encrypted = encrypt_data_gcm(payload_json)
    print(f"✅ Données chiffrées (premiers 100 caractères): {encrypted[:100]}...")
    print(f"📏 Longueur totale: {len(encrypted)} caractères")
    
    # Générer l'image QR code
    print("\n📱 Génération de l'image QR code...")
    qr = qrcode.QRCode(
        version=1,
        error_correction=qrcode.constants.ERROR_CORRECT_H,
        box_size=10,
        border=4,
    )
    qr.add_data(encrypted)
    qr.make(fit=True)
    
    img = qr.make_image(fill_color="black", back_color="white")
    img.save(ADMIN_QR_PATH)
    print(f"✅ QR code sauvegardé: {ADMIN_QR_PATH}")
    
    # Sauvegarder les données admin dans la base de données
    admin_db = {
        "admin_id": ADMIN_DATA["admin_id"],
        "encrypted_qr": encrypted,
        "data": ADMIN_DATA,
        "created_at": ADMIN_DATA["created_at"],
        "active": True
    }
    
    # Charger la base de données existante
    if os.path.exists(ADMIN_DB_PATH):
        with open(ADMIN_DB_PATH, 'r', encoding='utf-8') as f:
            admins = json.load(f)
    else:
        admins = []
    
    # Vérifier si l'admin existe déjà
    existing_admin = next((a for a in admins if a['admin_id'] == ADMIN_DATA['admin_id']), None)
    if existing_admin:
        # Mettre à jour l'admin existant
        admins = [a for a in admins if a['admin_id'] != ADMIN_DATA['admin_id']]
        admins.append(admin_db)
        print(f"✅ Admin mis à jour dans la base de données")
    else:
        # Ajouter le nouvel admin
        admins.append(admin_db)
        print(f"✅ Admin ajouté à la base de données")
    
    # Sauvegarder
    with open(ADMIN_DB_PATH, 'w', encoding='utf-8') as f:
        json.dump(admins, f, indent=2, ensure_ascii=False)
    
    print(f"   Total admins: {len(admins)}")
    
    print("\n" + "=" * 70)
    print("✅ QR CODE ADMIN GÉNÉRÉ AVEC SUCCÈS!")
    print("=" * 70)
    print(f"\n📁 Fichier QR code: {ADMIN_QR_PATH}")
    print(f"📋 Admin ID: {ADMIN_DATA['admin_id']}")
    print(f"🔑 Encrypted QR: {encrypted[:50]}...")
    
    print("\n📱 Pour tester:")
    print("   1. Ouvrez le fichier 'admin_qr_code.png' sur votre ordinateur")
    print("   2. Scannez-le avec l'application Flutter")
    print("   3. L'application devrait détecter que c'est un admin")
    print("   4. Le dashboard admin s'affichera automatiquement")
    
    print("\n🔗 URL API de test:")
    print("   http://localhost:8000/api/admin/verify?qr=<contenu_scanné>")
    print("\n" + "=" * 70)

if __name__ == "__main__":
    generate_admin_qr()

