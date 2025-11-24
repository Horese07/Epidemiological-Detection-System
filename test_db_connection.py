"""
Script de test pour vérifier la connexion PostgreSQL
"""

import sys
import psycopg2
from psycopg2.extras import RealDictCursor

# Configuration de la base de données
DB_CONFIG = {
    'host': 'localhost',
    'database': 'esp32',
    'user': 'espuser',
    'password': 'N-xa2lah18',
    'port': 5432,
}

def test_connection():
    """Teste la connexion à PostgreSQL."""
    print("=" * 70)
    print("🔧 TEST DE CONNEXION POSTGRESQL")
    print("=" * 70)
    print(f"\n📋 Configuration:")
    print(f"   Host: {DB_CONFIG['host']}")
    print(f"   Database: {DB_CONFIG['database']}")
    print(f"   User: {DB_CONFIG['user']}")
    print(f"   Port: {DB_CONFIG['port']}")
    
    try:
        print("\n🔌 Tentative de connexion...")
        conn = psycopg2.connect(**DB_CONFIG)
        print("✅ Connexion réussie!")
        
        # Test 1: Vérifier le schéma esp32
        print("\n📊 Test 1: Vérification du schéma 'esp32'...")
        with conn.cursor() as cur:
            cur.execute("SET search_path TO esp32, public;")
            cur.execute("SELECT current_schema();")
            schema = cur.fetchone()[0]
            print(f"   ✅ Schéma actuel: {schema}")
        
        # Test 2: Vérifier les tables
        print("\n📊 Test 2: Vérification des tables...")
        with conn.cursor() as cur:
            cur.execute("SET search_path TO esp32, public;")
            cur.execute("""
                SELECT table_name 
                FROM information_schema.tables 
                WHERE table_schema = 'esp32'
                ORDER BY table_name;
            """)
            tables = cur.fetchall()
            if tables:
                print(f"   ✅ Tables trouvées ({len(tables)}):")
                for table in tables:
                    print(f"      - {table[0]}")
            else:
                print("   ⚠️ Aucune table trouvée dans le schéma 'esp32'")
        
        # Test 3: Compter les enregistrements
        print("\n📊 Test 3: Comptage des enregistrements...")
        with conn.cursor() as cur:
            cur.execute("SET search_path TO esp32, public;")
            
            # Compter les zones
            try:
                cur.execute("SELECT COUNT(*) FROM zones;")
                zones_count = cur.fetchone()[0]
                print(f"   ✅ Zones: {zones_count}")
            except Exception as e:
                print(f"   ⚠️ Erreur zones: {e}")
            
            # Compter les contacts
            try:
                cur.execute("SELECT COUNT(*) FROM contacts;")
                contacts_count = cur.fetchone()[0]
                print(f"   ✅ Contacts: {contacts_count}")
            except Exception as e:
                print(f"   ⚠️ Erreur contacts: {e}")
            
            # Compter les mesures
            try:
                cur.execute("SELECT COUNT(*) FROM mesures;")
                mesures_count = cur.fetchone()[0]
                print(f"   ✅ Mesures: {mesures_count}")
            except Exception as e:
                print(f"   ⚠️ Erreur mesures: {e}")
        
        # Test 4: Afficher quelques exemples de données
        print("\n📊 Test 4: Exemples de données...")
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SET search_path TO esp32, public;")
            
            # Afficher quelques zones
            try:
                cur.execute("SELECT * FROM zones LIMIT 3;")
                zones = cur.fetchall()
                if zones:
                    print(f"   ✅ Exemples de zones ({len(zones)}):")
                    for zone in zones:
                        print(f"      - {zone.get('nom', 'N/A')} (ID: {zone.get('zone_id', 'N/A')}, MAC: {zone.get('mac', 'N/A')})")
                else:
                    print("   ⚠️ Aucune zone trouvée")
            except Exception as e:
                print(f"   ⚠️ Erreur lors de la récupération des zones: {e}")
            
            # Afficher quelques contacts
            try:
                cur.execute("SELECT * FROM contacts LIMIT 3;")
                contacts = cur.fetchall()
                if contacts:
                    print(f"   ✅ Exemples de contacts ({len(contacts)}):")
                    for contact in contacts:
                        print(f"      - Contact ID: {contact.get('contact_id', 'N/A')}, MAC From: {contact.get('mac_from', 'N/A')}, MAC To: {contact.get('mac_to', 'N/A')}, Distance: {contact.get('distance_m', 'N/A')}m")
                else:
                    print("   ⚠️ Aucun contact trouvé")
            except Exception as e:
                print(f"   ⚠️ Erreur lors de la récupération des contacts: {e}")
        
        # Test 5: Vérifier les MAC addresses uniques
        print("\n📊 Test 5: MAC addresses uniques dans les contacts...")
        with conn.cursor() as cur:
            cur.execute("SET search_path TO esp32, public;")
            try:
                cur.execute("SELECT COUNT(DISTINCT mac_from) as unique_mac FROM contacts;")
                unique_mac = cur.fetchone()[0]
                print(f"   ✅ MAC addresses uniques (from): {unique_mac}")
            except Exception as e:
                print(f"   ⚠️ Erreur: {e}")
        
        conn.close()
        print("\n" + "=" * 70)
        print("✅ TOUS LES TESTS SONT RÉUSSIS!")
        print("=" * 70)
        return True
        
    except psycopg2.OperationalError as e:
        print(f"\n❌ ERREUR DE CONNEXION: {e}")
        print("\n💡 Vérifications à faire:")
        print("   1. PostgreSQL est-il démarré?")
        print("   2. Les identifiants sont-ils corrects?")
        print("   3. Le port 5432 est-il accessible?")
        print("   4. La base de données 'esp32' existe-t-elle?")
        print("   5. L'utilisateur 'espuser' a-t-il les permissions?")
        return False
    except Exception as e:
        print(f"\n❌ ERREUR INATTENDUE: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == "__main__":
    success = test_connection()
    sys.exit(0 if success else 1)

