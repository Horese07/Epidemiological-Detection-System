"""
Génère des QR codes pour chaque contact depuis PostgreSQL.
Chaque QR code contient les données chiffrées du contact.
"""

import json
import os
from datetime import datetime
import qrcode
from core.security import encrypt_data
from core.database import init_db_pool, test_connection, get_all_contacts

# Configuration
OUT_DIR = 'qr_codes_postgres'
OUT_DB = 'contacts_postgres_db.json'

def ensure_dir(path: str):
    """Créer le répertoire s'il n'existe pas."""
    os.makedirs(path, exist_ok=True)


def generate_qr_for_contact(contact: dict) -> tuple[str, str]:
    """
    Génère un QR code pour un contact.
    
    Args:
        contact: Dictionnaire contenant les données du contact
    
    Returns:
        Tuple (encrypted_payload, qr_file_path)
    """
    # Créer le payload JSON avec les données du contact
    # Convertir mac_from et mac_to en from_hash et to_hash pour compatibilité
    payload = {
        "contact_id": str(contact.get('contact_id', '')),
        "from_hash": contact.get('mac_from', '').replace(':', '').lower(),  # Convertir MAC en hash
        "to_hash": contact.get('mac_to', '').replace(':', '').lower() if contact.get('mac_to') else '',
        "distance_meters": str(contact.get('distance_m', 0.0)),
        "pos_id": str(contact.get('zone_id', '')),
        "rssi": contact.get('rssi'),
        "zone_nom": contact.get('zone_nom'),
        "detected_at": contact.get('ts', datetime.now().isoformat()),
        # Ajouter les données PostgreSQL originales
        "mac_from": contact.get('mac_from'),
        "mac_to": contact.get('mac_to'),
        "zone_id": contact.get('zone_id'),
    }
    
    # Convertir en JSON
    payload_json = json.dumps(payload, indent=2)
    
    # Chiffrer les données
    encrypted_payload = encrypt_data(payload_json)
    
    # Générer le QR code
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
    
    # Nom du fichier basé sur contact_id
    contact_id = contact.get('contact_id', 'unknown')
    qr_filename = f"{contact_id}.png"
    qr_path = os.path.join(OUT_DIR, qr_filename)
    
    # Sauvegarder l'image
    img.save(qr_path)
    
    return encrypted_payload, qr_path


def generate_all_qr_codes():
    """Génère des QR codes pour tous les contacts dans PostgreSQL."""
    print("🔧 Génération des QR codes depuis PostgreSQL...")
    
    # Initialiser la connexion PostgreSQL
    if not init_db_pool():
        print("❌ Impossible d'initialiser PostgreSQL")
        return
    
    if not test_connection():
        print("❌ PostgreSQL non accessible")
        return
    
    # Créer le répertoire de sortie
    ensure_dir(OUT_DIR)
    
    # Récupérer tous les contacts
    print("📥 Récupération des contacts depuis PostgreSQL...")
    contacts = get_all_contacts(limit=10000)  # Limite élevée pour récupérer tous les contacts
    
    if not contacts:
        print("⚠️ Aucun contact trouvé dans PostgreSQL")
        return
    
    print(f"✅ {len(contacts)} contacts récupérés")
    
    # Générer les QR codes
    contacts_db = []
    qr_generated = 0
    qr_failed = 0
    
    for contact in contacts:
        try:
            encrypted_payload, qr_path = generate_qr_for_contact(contact)
            
            # Ajouter à la base de données JSON (pour compatibilité)
            contact_entry = {
                "contact_id": str(contact.get('contact_id', '')),
                "from_hash": contact.get('mac_from', '').replace(':', '').lower(),
                "to_hash": contact.get('mac_to', '').replace(':', '').lower() if contact.get('mac_to') else '',
                "distance_meters": str(contact.get('distance_m', 0.0)),
                "pos_id": str(contact.get('zone_id', '')),
                "detected_at": contact.get('ts', datetime.now().isoformat()),
                "encrypted_qr": encrypted_payload,
                # Données PostgreSQL originales
                "mac_from": contact.get('mac_from'),
                "mac_to": contact.get('mac_to'),
                "zone_id": contact.get('zone_id'),
                "rssi": contact.get('rssi'),
                "zone_nom": contact.get('zone_nom'),
                "zone_emplacement": contact.get('zone_emplacement'),
            }
            contacts_db.append(contact_entry)
            qr_generated += 1
            
            if qr_generated % 10 == 0:
                print(f"   ✅ {qr_generated} QR codes générés...")
        except Exception as e:
            print(f"❌ Erreur lors de la génération du QR pour contact {contact.get('contact_id')}: {e}")
            qr_failed += 1
    
    # Sauvegarder la base de données JSON
    with open(OUT_DB, 'w', encoding='utf-8') as f:
        json.dump(contacts_db, f, indent=2, ensure_ascii=False)
    
    print("\n" + "=" * 70)
    print("✅ GÉNÉRATION DES QR CODES TERMINÉE!")
    print("=" * 70)
    print(f"📊 Statistiques:")
    print(f"   Total contacts: {len(contacts)}")
    print(f"   QR codes générés: {qr_generated}")
    print(f"   QR codes échoués: {qr_failed}")
    print(f"\n📁 Fichiers générés:")
    print(f"   Répertoire QR codes: {OUT_DIR}/")
    print(f"   Base de données JSON: {OUT_DB}")
    print("\n" + "=" * 70)


if __name__ == "__main__":
    generate_all_qr_codes()

