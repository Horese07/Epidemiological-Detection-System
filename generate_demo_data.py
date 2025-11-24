"""
Script pour générer des données de démonstration réalistes
Remplit toutes les tables avec des données cohérentes
"""

import psycopg2
from psycopg2.extras import RealDictCursor
import random
from datetime import datetime, timedelta
import hashlib

# Configuration de la base de données
DB_CONFIG = {
    'host': 'localhost',
    'database': 'esp32',
    'user': 'espuser',
    'password': 'N-xa2lah18',
    'port': 5432,
}

# Zones disponibles
ZONES = [
    {'nom': 'Terrain', 'emplacement': 'Terrain de sport', 'mac': '48:e7:29:97:de:f0'},
    {'nom': 'Bus Way', 'emplacement': 'Arrêt de bus', 'mac': '48:e7:29:97:de:f1'},
    {'nom': 'Amphi 5', 'emplacement': 'Amphithéâtre 5', 'mac': '48:e7:29:97:de:f2'},
    {'nom': 'Salle A5', 'emplacement': 'Salle de classe A5', 'mac': '48:e7:29:97:de:f3'},
]

# Générer des UUID réalistes (64 caractères hex)
def generate_uuid(name: str) -> str:
    """Génère un UUID basé sur un nom."""
    hash_obj = hashlib.sha256(name.encode())
    return hash_obj.hexdigest()

def generate_demo_data():
    """Génère toutes les données de démonstration."""
    print("=" * 70)
    print("🔧 GÉNÉRATION DES DONNÉES DE DÉMONSTRATION")
    print("=" * 70)
    
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        cur = conn.cursor()
        
        # Utiliser le schéma esp32
        cur.execute("SET search_path TO esp32, public;")
        
        # =====================================================
        # 1. CRÉER LES TABLES SUPPLÉMENTAIRES
        # =====================================================
        print("\n📊 Étape 1: Création des tables supplémentaires...")
        
        # Créer les tables une par une avec gestion d'erreurs
        tables_sql = [
            """CREATE TABLE IF NOT EXISTS patients_positifs (
                patient_id SERIAL PRIMARY KEY,
                uuid_bracelet TEXT NOT NULL UNIQUE,
                date_detection TIMESTAMPTZ DEFAULT now(),
                date_test_positif TIMESTAMPTZ,
                maladie TEXT DEFAULT 'COVID-19',
                statut TEXT DEFAULT 'actif',
                notes TEXT,
                admin_id TEXT,
                created_at TIMESTAMPTZ DEFAULT now()
            );""",
            """CREATE TABLE IF NOT EXISTS contacts_risque (
                risque_id SERIAL PRIMARY KEY,
                uuid_bracelet TEXT NOT NULL,
                patient_source_uuid TEXT NOT NULL,
                niveau_risque TEXT NOT NULL,
                score_risque INTEGER DEFAULT 0,
                date_contact TIMESTAMPTZ,
                duree_contact_minutes REAL,
                distance_moyenne REAL,
                zone_id INTEGER REFERENCES zones(zone_id),
                statut TEXT DEFAULT 'en_attente',
                date_notification TIMESTAMPTZ,
                date_test TIMESTAMPTZ,
                resultat_test TEXT,
                admin_id TEXT,
                created_at TIMESTAMPTZ DEFAULT now(),
                updated_at TIMESTAMPTZ DEFAULT now()
            );""",
            """CREATE TABLE IF NOT EXISTS alertes (
                alerte_id SERIAL PRIMARY KEY,
                titre TEXT NOT NULL,
                message TEXT NOT NULL,
                type_alerte TEXT NOT NULL,
                niveau_urgence TEXT DEFAULT 'modere',
                maladie TEXT DEFAULT 'COVID-19',
                zone_id INTEGER REFERENCES zones(zone_id),
                uuid_cible TEXT,
                date_debut TIMESTAMPTZ DEFAULT now(),
                date_fin TIMESTAMPTZ,
                statut TEXT DEFAULT 'active',
                admin_id TEXT NOT NULL,
                created_at TIMESTAMPTZ DEFAULT now()
            );""",
            """CREATE TABLE IF NOT EXISTS notifications (
                notification_id SERIAL PRIMARY KEY,
                uuid_bracelet TEXT NOT NULL,
                type_notification TEXT NOT NULL,
                titre TEXT NOT NULL,
                message TEXT NOT NULL,
                lu BOOLEAN DEFAULT FALSE,
                date_envoi TIMESTAMPTZ DEFAULT now(),
                date_lecture TIMESTAMPTZ,
                alerte_id INTEGER REFERENCES alertes(alerte_id),
                contact_risque_id INTEGER REFERENCES contacts_risque(risque_id),
                created_at TIMESTAMPTZ DEFAULT now()
            );""",
            """CREATE TABLE IF NOT EXISTS conseils_periodiques (
                conseil_id SERIAL PRIMARY KEY,
                titre TEXT NOT NULL,
                contenu TEXT NOT NULL,
                categorie TEXT NOT NULL,
                frequence TEXT DEFAULT 'quotidien',
                priorite INTEGER DEFAULT 5,
                date_debut TIMESTAMPTZ DEFAULT now(),
                date_fin TIMESTAMPTZ,
                actif BOOLEAN DEFAULT TRUE,
                admin_id TEXT,
                created_at TIMESTAMPTZ DEFAULT now()
            );""",
            """CREATE TABLE IF NOT EXISTS statistiques_journalieres (
                stat_id SERIAL PRIMARY KEY,
                date_stat DATE NOT NULL UNIQUE,
                total_cas_positifs INTEGER DEFAULT 0,
                nouveaux_cas INTEGER DEFAULT 0,
                cas_gueris INTEGER DEFAULT 0,
                cas_actifs INTEGER DEFAULT 0,
                contacts_identifies INTEGER DEFAULT 0,
                contacts_notifies INTEGER DEFAULT 0,
                contacts_testes INTEGER DEFAULT 0,
                zones_affectees INTEGER DEFAULT 0,
                alertes_actives INTEGER DEFAULT 0,
                notifications_envoyees INTEGER DEFAULT 0,
                created_at TIMESTAMPTZ DEFAULT now()
            );"""
        ]
        
        for sql in tables_sql:
            try:
                cur.execute(sql)
            except Exception as e:
                if 'already exists' not in str(e).lower():
                    print(f"   ⚠️ {e}")
        
        # Créer les index
        indexes_sql = [
            "CREATE INDEX IF NOT EXISTS idx_patients_positifs_uuid ON patients_positifs (uuid_bracelet);",
            "CREATE INDEX IF NOT EXISTS idx_patients_positifs_date ON patients_positifs (date_detection DESC);",
            "CREATE INDEX IF NOT EXISTS idx_contacts_risque_uuid ON contacts_risque (uuid_bracelet);",
            "CREATE INDEX IF NOT EXISTS idx_contacts_risque_niveau ON contacts_risque (niveau_risque);",
            "CREATE INDEX IF NOT EXISTS idx_alertes_statut ON alertes (statut);",
            "CREATE INDEX IF NOT EXISTS idx_notifications_uuid ON notifications (uuid_bracelet);",
            "CREATE INDEX IF NOT EXISTS idx_stats_date ON statistiques_journalieres (date_stat DESC);",
        ]
        
        for sql in indexes_sql:
            try:
                cur.execute(sql)
            except Exception as e:
                pass
        
        conn.commit()
        print("   ✅ Tables créées")
        
        # =====================================================
        # 2. INSÉRER LES ZONES
        # =====================================================
        print("\n📊 Étape 2: Insertion des zones...")
        zone_ids = {}
        for zone in ZONES:
            cur.execute("""
                INSERT INTO zones (nom, emplacement, mac)
                VALUES (%s, %s, %s)
                ON CONFLICT (mac) DO UPDATE
                SET nom = EXCLUDED.nom, emplacement = EXCLUDED.emplacement
                RETURNING zone_id;
            """, (zone['nom'], zone['emplacement'], zone['mac']))
            zone_id = cur.fetchone()[0]
            zone_ids[zone['nom']] = zone_id
            print(f"   ✅ Zone '{zone['nom']}' (ID: {zone_id})")
        
        # =====================================================
        # 3. GÉNÉRER DES BRACELETS (UUID)
        # =====================================================
        print("\n📊 Étape 3: Génération des bracelets...")
        num_bracelets = 50
        bracelets = []
        for i in range(1, num_bracelets + 1):
            uuid = generate_uuid(f"bracelet_{i}_{random.randint(1000, 9999)}")
            bracelets.append({
                'uuid': uuid,
                'name': f'Bracelet_{i:03d}'
            })
        print(f"   ✅ {len(bracelets)} bracelets générés")
        
        # =====================================================
        # 4. INSÉRER DES CONTACTS
        # =====================================================
        print("\n📊 Étape 4: Insertion des contacts...")
        num_contacts = 200
        contacts_inserted = 0
        
        for _ in range(num_contacts):
            # Sélectionner deux bracelets aléatoires
            bracelet_from = random.choice(bracelets)
            bracelet_to = random.choice([b for b in bracelets if b['uuid'] != bracelet_from['uuid']])
            
            # Sélectionner une zone aléatoire
            zone = random.choice(list(zone_ids.items()))
            zone_id = zone[1]
            
            # Générer des données réalistes
            distance = round(random.uniform(0.5, 5.0), 2)
            rssi = random.randint(-90, -40)
            
            # Date aléatoire dans les 30 derniers jours
            days_ago = random.randint(0, 30)
            contact_time = datetime.now() - timedelta(days=days_ago, hours=random.randint(0, 23), minutes=random.randint(0, 59))
            
            try:
                cur.execute("""
                    INSERT INTO contacts (uuid_from, uuid_to, mac_from, mac_to, zone_id, rssi, distance_m, ts)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s);
                """, (
                    bracelet_from['uuid'],
                    bracelet_to['uuid'],
                    ':'.join([f"{random.randint(0, 255):02x}" for _ in range(6)]),
                    ':'.join([f"{random.randint(0, 255):02x}" for _ in range(6)]),
                    zone_id,
                    rssi,
                    distance,
                    contact_time
                ))
                contacts_inserted += 1
            except Exception as e:
                pass  # Ignorer les doublons
        
        print(f"   ✅ {contacts_inserted} contacts insérés")
        
        # =====================================================
        # 5. INSÉRER DES MESURES ENVIRONNEMENTALES
        # =====================================================
        print("\n📊 Étape 5: Insertion des mesures environnementales...")
        mesures_inserted = 0
        
        for zone_name, zone_id in zone_ids.items():
            # Générer des mesures pour chaque zone (10 par jour sur 30 jours)
            for day in range(30):
                for hour in range(0, 24, 3):  # Toutes les 3 heures
                    measure_time = datetime.now() - timedelta(days=day, hours=hour)
                    
                    temp = round(random.uniform(18.0, 28.0), 1)
                    humi = round(random.uniform(30.0, 70.0), 1)
                    co2 = random.randint(350, 1200)
                    pm25 = random.randint(5, 50)
                    
                    try:
                        cur.execute("""
                            INSERT INTO mesures (zone_id, temp, humi, co2, pm25, ts)
                            VALUES (%s, %s, %s, %s, %s, %s);
                        """, (zone_id, temp, humi, co2, pm25, measure_time))
                        mesures_inserted += 1
                    except Exception as e:
                        pass
        
        print(f"   ✅ {mesures_inserted} mesures insérées")
        
        # =====================================================
        # 6. INSÉRER DES PATIENTS POSITIFS
        # =====================================================
        print("\n📊 Étape 6: Insertion des patients positifs...")
        num_positifs = 5
        patients_positifs = []
        bracelets_utilises = set()
        
        for i in range(num_positifs):
            # Sélectionner un bracelet non utilisé
            bracelet = random.choice([b for b in bracelets if b['uuid'] not in bracelets_utilises])
            bracelets_utilises.add(bracelet['uuid'])
            
            date_test = datetime.now() - timedelta(days=random.randint(1, 15))
            date_detection = date_test - timedelta(days=random.randint(0, 3))
            
            statut = random.choice(['actif', 'actif', 'guéri', 'guéri'])  # Plus d'actifs
            
            try:
                cur.execute("""
                    INSERT INTO patients_positifs (uuid_bracelet, date_detection, date_test_positif, maladie, statut, admin_id)
                    VALUES (%s, %s, %s, %s, %s, %s)
                    RETURNING patient_id;
                """, (
                    bracelet['uuid'],
                    date_detection,
                    date_test,
                    'COVID-19',
                    statut,
                    'ADMIN_001'
                ))
                patient_id = cur.fetchone()[0]
                patients_positifs.append({
                    'patient_id': patient_id,
                    'uuid': bracelet['uuid']
                })
                print(f"   ✅ Patient positif {patient_id} (UUID: {bracelet['uuid'][:16]}...)")
            except Exception as e:
                if 'unique' not in str(e).lower():
                    print(f"   ⚠️ Erreur: {e}")
                # Continuer avec le prochain bracelet
        
        # =====================================================
        # 7. INSÉRER DES CONTACTS À RISQUE
        # =====================================================
        print("\n📊 Étape 7: Insertion des contacts à risque...")
        risques_inserted = 0
        
        for patient in patients_positifs:
            # Trouver les contacts de ce patient (en tant que source)
            cur.execute("""
                SELECT uuid_to, zone_id, AVG(distance_m) as avg_dist, COUNT(*) as count
                FROM contacts
                WHERE uuid_from = %s
                GROUP BY uuid_to, zone_id
                HAVING COUNT(*) >= 1
                LIMIT 15;
            """, (patient['uuid'],))
            
            contacts = cur.fetchall()
            
            # Si pas de contacts comme source, chercher comme destination
            if not contacts:
                cur.execute("""
                    SELECT uuid_from, zone_id, AVG(distance_m) as avg_dist, COUNT(*) as count
                    FROM contacts
                    WHERE uuid_to = %s
                    GROUP BY uuid_from, zone_id
                    HAVING COUNT(*) >= 1
                    LIMIT 15;
                """, (patient['uuid'],))
                contacts = cur.fetchall()
                is_reverse = True
            else:
                is_reverse = False
            
            for contact in contacts:
                uuid_contact = contact[0] if not is_reverse else contact[0]
                zone_id = contact[1] if contact[1] else random.choice(list(zone_ids.values()))
                avg_dist = float(contact[2]) if contact[2] else random.uniform(1.0, 3.0)
                count = contact[3] if contact[3] else random.randint(1, 5)
                
                # Calculer le niveau de risque
                if avg_dist < 1.0 and count >= 5:
                    niveau = 'critique'
                    score = random.randint(80, 100)
                elif avg_dist < 1.5 and count >= 3:
                    niveau = 'eleve'
                    score = random.randint(60, 79)
                elif avg_dist < 2.5:
                    niveau = 'moyen'
                    score = random.randint(40, 59)
                else:
                    niveau = 'faible'
                    score = random.randint(20, 39)
                
                date_contact = datetime.now() - timedelta(days=random.randint(1, 10))
                duree = random.uniform(2.0, 30.0)
                
                statut = random.choice(['en_attente', 'notifié', 'testé'])
                if statut == 'testé':
                    resultat = random.choice(['négatif', 'négatif', 'négatif', 'positif'])
                else:
                    resultat = 'en_attente'
                
                try:
                    cur.execute("""
                        INSERT INTO contacts_risque (
                            uuid_bracelet, patient_source_uuid, niveau_risque, score_risque,
                            date_contact, duree_contact_minutes, distance_moyenne, zone_id,
                            statut, resultat_test, admin_id
                        )
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s);
                    """, (
                        uuid_contact,
                        patient['uuid'],
                        niveau,
                        score,
                        date_contact,
                        duree,
                        avg_dist,
                        zone_id,
                        statut,
                        resultat,
                        'ADMIN_001'
                    ))
                    risques_inserted += 1
                except Exception as e:
                    pass  # Ignorer les doublons
        
        print(f"   ✅ {risques_inserted} contacts à risque insérés")
        
        # =====================================================
        # 8. INSÉRER DES ALERTES
        # =====================================================
        print("\n📊 Étape 8: Insertion des alertes...")
        alertes_data = [
            {
                'titre': 'Alerte Zone Terrain',
                'message': 'Cas positif détecté dans la zone Terrain. Évitez cette zone si possible.',
                'type': 'zone',
                'niveau': 'eleve',
                'zone_id': zone_ids['Terrain']
            },
            {
                'titre': 'Contact à risque élevé',
                'message': 'Vous avez été en contact avec une personne testée positive. Surveillez vos symptômes.',
                'type': 'contact',
                'niveau': 'eleve',
                'zone_id': None
            },
            {
                'titre': 'Rappel: Mesures de prévention',
                'message': 'N\'oubliez pas de respecter les gestes barrières et de porter un masque.',
                'type': 'general',
                'niveau': 'modere',
                'zone_id': None
            },
        ]
        
        for alerte in alertes_data:
            cur.execute("""
                INSERT INTO alertes (titre, message, type_alerte, niveau_urgence, zone_id, admin_id, statut)
                VALUES (%s, %s, %s, %s, %s, %s, %s);
            """, (
                alerte['titre'],
                alerte['message'],
                alerte['type'],
                alerte['niveau'],
                alerte['zone_id'],
                'ADMIN_001',
                'active'
            ))
        
        print(f"   ✅ {len(alertes_data)} alertes insérées")
        
        # =====================================================
        # 9. INSÉRER DES NOTIFICATIONS
        # =====================================================
        print("\n📊 Étape 9: Insertion des notifications...")
        notifications_inserted = 0
        
        # Notifications pour les contacts à risque
        cur.execute("SELECT uuid_bracelet FROM contacts_risque LIMIT 20;")
        contacts_notifies = cur.fetchall()
        
        for contact in contacts_notifies:
            uuid = contact[0]
            cur.execute("""
                INSERT INTO notifications (uuid_bracelet, type_notification, titre, message, lu)
                VALUES (%s, %s, %s, %s, %s)
                ON CONFLICT DO NOTHING;
            """, (
                uuid,
                'contact',
                'Contact à risque détecté',
                'Vous avez été en contact avec une personne testée positive. Surveillez vos symptômes et consultez un médecin si nécessaire.',
                random.choice([True, False])
            ))
            notifications_inserted += 1
        
        print(f"   ✅ {notifications_inserted} notifications insérées")
        
        # =====================================================
        # 10. INSÉRER DES CONSEILS PÉRIODIQUES
        # =====================================================
        print("\n📊 Étape 10: Insertion des conseils périodiques...")
        conseils_data = [
            {
                'titre': 'Lavez-vous les mains régulièrement',
                'contenu': 'Lavez-vous les mains avec du savon pendant au moins 20 secondes, surtout après être allé dans un lieu public.',
                'categorie': 'prevention',
                'frequence': 'quotidien',
                'priorite': 9
            },
            {
                'titre': 'Portez un masque',
                'contenu': 'Portez un masque dans les espaces publics fermés et lorsque la distanciation sociale est difficile.',
                'categorie': 'prevention',
                'frequence': 'quotidien',
                'priorite': 10
            },
            {
                'titre': 'Symptômes à surveiller',
                'contenu': 'Fièvre, toux, difficultés respiratoires, perte de goût ou d\'odorat. Consultez un médecin si vous présentez ces symptômes.',
                'categorie': 'symptomes',
                'frequence': 'quotidien',
                'priorite': 8
            },
            {
                'titre': 'Maintenez la distanciation sociale',
                'contenu': 'Gardez au moins 1,5 mètre de distance avec les autres personnes, même si elles ne semblent pas malades.',
                'categorie': 'prevention',
                'frequence': 'quotidien',
                'priorite': 9
            },
        ]
        
        for conseil in conseils_data:
            cur.execute("""
                INSERT INTO conseils_periodiques (titre, contenu, categorie, frequence, priorite, admin_id, actif)
                VALUES (%s, %s, %s, %s, %s, %s, %s);
            """, (
                conseil['titre'],
                conseil['contenu'],
                conseil['categorie'],
                conseil['frequence'],
                conseil['priorite'],
                'ADMIN_001',
                True
            ))
        
        print(f"   ✅ {len(conseils_data)} conseils insérés")
        
        # =====================================================
        # 11. INSÉRER DES STATISTIQUES JOURNALIÈRES
        # =====================================================
        print("\n📊 Étape 11: Insertion des statistiques journalières...")
        stats_inserted = 0
        
        for day in range(30):
            date_stat = datetime.now().date() - timedelta(days=day)
            
            # Compter les cas pour cette date
            cur.execute("""
                SELECT 
                    COUNT(*) FILTER (WHERE date_test_positif::date = %s) as nouveaux,
                    COUNT(*) FILTER (WHERE statut = 'actif' AND date_test_positif::date <= %s) as actifs,
                    COUNT(*) FILTER (WHERE statut = 'guéri' AND date_test_positif::date <= %s) as gueris
                FROM patients_positifs;
            """, (date_stat, date_stat, date_stat))
            
            result = cur.fetchone()
            nouveaux = result[0] if result[0] else random.randint(0, 3)
            actifs = result[1] if result[1] else random.randint(2, 8)
            gueris = result[2] if result[2] else random.randint(0, 5)
            
            cur.execute("""
                INSERT INTO statistiques_journalieres (
                    date_stat, total_cas_positifs, nouveaux_cas, cas_actifs, cas_gueris,
                    contacts_identifies, contacts_notifies, zones_affectees, alertes_actives
                )
                VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
                ON CONFLICT (date_stat) DO UPDATE
                SET total_cas_positifs = EXCLUDED.total_cas_positifs,
                    nouveaux_cas = EXCLUDED.nouveaux_cas,
                    cas_actifs = EXCLUDED.cas_actifs,
                    cas_gueris = EXCLUDED.cas_gueris;
            """, (
                date_stat,
                actifs + gueris,
                nouveaux,
                actifs,
                gueris,
                random.randint(10, 50),
                random.randint(5, 30),
                random.randint(1, 4),
                random.randint(1, 5)
            ))
            stats_inserted += 1
        
        print(f"   ✅ {stats_inserted} statistiques insérées")
        
        conn.commit()
        cur.close()
        conn.close()
        
        print("\n" + "=" * 70)
        print("✅ GÉNÉRATION DES DONNÉES TERMINÉE AVEC SUCCÈS!")
        print("=" * 70)
        print(f"\n📊 Résumé:")
        print(f"   - Zones: {len(ZONES)}")
        print(f"   - Bracelets: {num_bracelets}")
        print(f"   - Contacts: {contacts_inserted}")
        print(f"   - Mesures: {mesures_inserted}")
        print(f"   - Patients positifs: {num_positifs}")
        print(f"   - Contacts à risque: {risques_inserted}")
        print(f"   - Alertes: {len(alertes_data)}")
        print(f"   - Notifications: {notifications_inserted}")
        print(f"   - Conseils: {len(conseils_data)}")
        print(f"   - Statistiques: {stats_inserted}")
        print("=" * 70)
        
        return True
        
    except Exception as e:
        print(f"\n❌ ERREUR: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == "__main__":
    import sys
    success = generate_demo_data()
    sys.exit(0 if success else 1)

