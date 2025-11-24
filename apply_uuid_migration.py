"""
Script pour appliquer la migration MAC → UUID dans PostgreSQL
"""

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

def apply_migration():
    """Applique la migration pour ajouter les colonnes UUID."""
    print("=" * 70)
    print("🔧 MIGRATION : MAC → UUID")
    print("=" * 70)
    
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        cur = conn.cursor()
        
        # Utiliser le schéma esp32
        cur.execute("SET search_path TO esp32, public;")
        
        print("\n📊 Étape 1: Ajout des colonnes UUID...")
        
        # Ajouter les colonnes UUID si elles n'existent pas
        cur.execute("""
            ALTER TABLE contacts 
            ADD COLUMN IF NOT EXISTS uuid_from TEXT,
            ADD COLUMN IF NOT EXISTS uuid_to TEXT;
        """)
        print("   ✅ Colonnes uuid_from et uuid_to ajoutées")
        
        print("\n📊 Étape 2: Migration des données MAC → UUID...")
        
        # Migrer les données MAC vers UUID
        cur.execute("""
            UPDATE contacts 
            SET uuid_from = REPLACE(mac_from::TEXT, ':', '')
            WHERE mac_from IS NOT NULL AND uuid_from IS NULL;
        """)
        mac_to_uuid_count = cur.rowcount
        print(f"   ✅ {mac_to_uuid_count} enregistrements migrés (mac_from → uuid_from)")
        
        cur.execute("""
            UPDATE contacts 
            SET uuid_to = REPLACE(mac_to::TEXT, ':', '')
            WHERE mac_to IS NOT NULL AND uuid_to IS NULL;
        """)
        mac_to_uuid_to_count = cur.rowcount
        print(f"   ✅ {mac_to_uuid_to_count} enregistrements migrés (mac_to → uuid_to)")
        
        print("\n📊 Étape 3: Création des index...")
        
        # Créer des index sur les nouvelles colonnes UUID
        cur.execute("""
            CREATE INDEX IF NOT EXISTS idx_contacts_uuid_from ON contacts (uuid_from);
        """)
        print("   ✅ Index idx_contacts_uuid_from créé")
        
        cur.execute("""
            CREATE INDEX IF NOT EXISTS idx_contacts_uuid_to ON contacts (uuid_to);
        """)
        print("   ✅ Index idx_contacts_uuid_to créé")
        
        cur.execute("""
            CREATE INDEX IF NOT EXISTS idx_contacts_uuid_from_ts ON contacts (uuid_from, ts DESC);
        """)
        print("   ✅ Index idx_contacts_uuid_from_ts créé")
        
        print("\n📊 Étape 4: Ajout des commentaires...")
        
        cur.execute("""
            COMMENT ON COLUMN contacts.uuid_from IS 'UUID du bracelet source (correspond au from_hash du QR code)';
        """)
        cur.execute("""
            COMMENT ON COLUMN contacts.uuid_to IS 'UUID du bracelet destination (correspond au to_hash du QR code)';
        """)
        print("   ✅ Commentaires ajoutés")
        
        # Vérifier les résultats
        print("\n📊 Étape 5: Vérification...")
        cur.execute("""
            SELECT 
                COUNT(*) as total,
                COUNT(uuid_from) as with_uuid_from,
                COUNT(uuid_to) as with_uuid_to
            FROM contacts;
        """)
        result = cur.fetchone()
        print(f"   ✅ Total contacts: {result[0]}")
        print(f"   ✅ Contacts avec uuid_from: {result[1]}")
        print(f"   ✅ Contacts avec uuid_to: {result[2]}")
        
        # Afficher quelques exemples
        cur.execute("""
            SELECT contact_id, uuid_from, uuid_to, mac_from, mac_to
            FROM contacts
            WHERE uuid_from IS NOT NULL
            LIMIT 3;
        """)
        examples = cur.fetchall()
        if examples:
            print("\n📋 Exemples de données migrées:")
            for ex in examples:
                print(f"   - Contact ID {ex[0]}: uuid_from={ex[1][:16] if ex[1] else 'N/A'}..., uuid_to={ex[2][:16] if ex[2] else 'N/A'}...")
        
        conn.commit()
        cur.close()
        conn.close()
        
        print("\n" + "=" * 70)
        print("✅ MIGRATION TERMINÉE AVEC SUCCÈS!")
        print("=" * 70)
        print("\n💡 Note: Les colonnes mac_from et mac_to sont conservées")
        print("   pour compatibilité, mais uuid_from et uuid_to seront")
        print("   utilisées par défaut dans le code.")
        print("=" * 70)
        
        return True
        
    except Exception as e:
        print(f"\n❌ ERREUR: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == "__main__":
    import sys
    success = apply_migration()
    sys.exit(0 if success else 1)

