"""
Créer des données de contact réalistes pour les tests.
Génère des pings continus (≥2 min) pour tester l'agrégation.
"""

import json
from datetime import datetime, timedelta
import hashlib

def generate_hash(contact_id: int) -> str:
    """Générer un hash consistant."""
    return hashlib.sha256(f"contact_{contact_id}".encode()).hexdigest()

def create_realistic_contacts():
    """Créer des pings réalistes avec des groupes continus."""
    contacts = []
    ping_id = 1
    base_time = datetime.now() - timedelta(days=1)
    
    # Créer 5 "groupes de contacts" (séquences continues)
    groups = [
        {
            'from': generate_hash(100),
            'to': generate_hash(101),
            'pos': 1,
            'start_offset_sec': 0,
            'duration_sec': 300,  # 5 min
            'ping_interval_sec': 30  # un ping toutes les 30 sec
        },
        {
            'from': generate_hash(100),
            'to': generate_hash(102),
            'pos': 1,
            'start_offset_sec': 600,
            'duration_sec': 240,  # 4 min
            'ping_interval_sec': 20
        },
        {
            'from': generate_hash(103),
            'to': generate_hash(104),
            'pos': 2,
            'start_offset_sec': 1200,
            'duration_sec': 150,  # 2.5 min
            'ping_interval_sec': 25
        },
        {
            'from': generate_hash(105),
            'to': generate_hash(106),
            'pos': 3,
            'start_offset_sec': 2000,
            'duration_sec': 600,  # 10 min
            'ping_interval_sec': 20
        },
        {
            'from': generate_hash(107),
            'to': generate_hash(108),
            'pos': 4,
            'start_offset_sec': 3000,
            'duration_sec': 180,  # 3 min
            'ping_interval_sec': 30
        },
    ]
    
    for group in groups:
        current_time = base_time + timedelta(seconds=group['start_offset_sec'])
        end_time = current_time + timedelta(seconds=group['duration_sec'])
        
        while current_time < end_time:
            contacts.append({
                'contact_id': ping_id,
                'from_hash': group['from'],
                'to_hash': group['to'],
                'distance_meters': round(1.2 + (ping_id % 5) * 0.2, 2),
                'pos_id': group['pos'],
                'detected_at': current_time.isoformat()
            })
            ping_id += 1
            current_time += timedelta(seconds=group['ping_interval_sec'])
    
    return contacts

def main():
    """Générer et sauvegarder les données."""
    print("Génération de données de contact réalistes...\n")
    
    contacts = create_realistic_contacts()
    
    # Sauvegarder
    with open('contacts_db.json', 'w', encoding='utf-8') as f:
        json.dump(contacts, f, indent=2)
    
    print(f"✓ {len(contacts)} pings générés (5 groupes de contacts continus)")
    print(f"✓ Sauvegardé dans 'contacts_db.json'")
    
    print("\nDétails des groupes:")
    print("  [1] Contact 100↔101: 5 min (pos_id=1)")
    print("  [2] Contact 100↔102: 4 min (pos_id=1)")
    print("  [3] Contact 103↔104: 2.5 min (pos_id=2)")
    print("  [4] Contact 105↔106: 10 min (pos_id=3) ⭐ Risque ÉLEVÉ")
    print("  [5] Contact 107↔108: 3 min (pos_id=4)")

if __name__ == '__main__':
    main()
