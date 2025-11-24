"""
Script pour vérifier les données de démonstration générées
"""

import psycopg2
from psycopg2.extras import RealDictCursor

DB_CONFIG = {
    'host': 'localhost',
    'database': 'esp32',
    'user': 'espuser',
    'password': 'N-xa2lah18',
    'port': 5432,
}

def verify_data():
    """Vérifie les données générées."""
    print("=" * 70)
    print("📊 VÉRIFICATION DES DONNÉES DE DÉMONSTRATION")
    print("=" * 70)
    
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        cur.execute("SET search_path TO esp32, public;")
        
        # Zones
        cur.execute("SELECT COUNT(*) as count FROM zones;")
        zones_count = cur.fetchone()['count']
        print(f"\n📍 Zones: {zones_count}")
        cur.execute("SELECT nom, emplacement FROM zones ORDER BY nom;")
        for zone in cur.fetchall():
            print(f"   - {zone['nom']}: {zone['emplacement']}")
        
        # Contacts
        cur.execute("SELECT COUNT(*) as count FROM contacts;")
        contacts_count = cur.fetchone()['count']
        print(f"\n👥 Contacts: {contacts_count}")
        
        # Mesures
        cur.execute("SELECT COUNT(*) as count FROM mesures;")
        mesures_count = cur.fetchone()['count']
        print(f"\n🌡️ Mesures environnementales: {mesures_count}")
        
        # Patients positifs
        cur.execute("SELECT COUNT(*) as count FROM patients_positifs;")
        patients_count = cur.fetchone()['count']
        print(f"\n🦠 Patients positifs: {patients_count}")
        cur.execute("SELECT patient_id, uuid_bracelet, statut, date_test_positif FROM patients_positifs ORDER BY date_test_positif DESC LIMIT 5;")
        for patient in cur.fetchall():
            print(f"   - Patient {patient['patient_id']}: {patient['uuid_bracelet'][:16]}... ({patient['statut']})")
        
        # Contacts à risque
        cur.execute("SELECT COUNT(*) as count FROM contacts_risque;")
        risques_count = cur.fetchone()['count']
        print(f"\n⚠️ Contacts à risque: {risques_count}")
        cur.execute("SELECT niveau_risque, COUNT(*) as count FROM contacts_risque GROUP BY niveau_risque;")
        for risque in cur.fetchall():
            print(f"   - {risque['niveau_risque']}: {risque['count']}")
        
        # Alertes
        cur.execute("SELECT COUNT(*) as count FROM alertes WHERE statut = 'active';")
        alertes_count = cur.fetchone()['count']
        print(f"\n🚨 Alertes actives: {alertes_count}")
        cur.execute("SELECT titre, type_alerte, niveau_urgence FROM alertes WHERE statut = 'active' LIMIT 3;")
        for alerte in cur.fetchall():
            print(f"   - {alerte['titre']} ({alerte['type_alerte']}, {alerte['niveau_urgence']})")
        
        # Notifications
        cur.execute("SELECT COUNT(*) as count FROM notifications;")
        notifs_count = cur.fetchone()['count']
        cur.execute("SELECT COUNT(*) as count FROM notifications WHERE lu = FALSE;")
        notifs_non_lues = cur.fetchone()['count']
        print(f"\n📬 Notifications: {notifs_count} (non lues: {notifs_non_lues})")
        
        # Conseils
        cur.execute("SELECT COUNT(*) as count FROM conseils_periodiques WHERE actif = TRUE;")
        conseils_count = cur.fetchone()['count']
        print(f"\n💡 Conseils actifs: {conseils_count}")
        cur.execute("SELECT titre, categorie FROM conseils_periodiques WHERE actif = TRUE LIMIT 3;")
        for conseil in cur.fetchall():
            print(f"   - {conseil['titre']} ({conseil['categorie']})")
        
        # Statistiques
        cur.execute("SELECT COUNT(*) as count FROM statistiques_journalieres;")
        stats_count = cur.fetchone()['count']
        print(f"\n📈 Statistiques journalières: {stats_count} jours")
        cur.execute("SELECT date_stat, nouveaux_cas, cas_actifs, cas_gueris FROM statistiques_journalieres ORDER BY date_stat DESC LIMIT 5;")
        for stat in cur.fetchall():
            print(f"   - {stat['date_stat']}: {stat['nouveaux_cas']} nouveaux, {stat['cas_actifs']} actifs, {stat['cas_gueris']} guéris")
        
        cur.close()
        conn.close()
        
        print("\n" + "=" * 70)
        print("✅ VÉRIFICATION TERMINÉE!")
        print("=" * 70)
        
        return True
        
    except Exception as e:
        print(f"\n❌ ERREUR: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == "__main__":
    import sys
    success = verify_data()
    sys.exit(0 if success else 1)

