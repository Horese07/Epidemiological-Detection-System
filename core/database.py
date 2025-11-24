"""
Service de connexion PostgreSQL
Gère la connexion à la base de données PostgreSQL locale
"""

import psycopg2
from psycopg2.extras import RealDictCursor
from psycopg2 import pool
from typing import Optional, Dict, List
import os
from datetime import datetime
from contextlib import contextmanager

# Configuration de la base de données
DB_CONFIG = {
    'host': 'localhost',
    'database': 'esp32',
    'user': 'espuser',
    'password': 'N-xa2lah18',
    'port': 5432,
}

# Pool de connexions
_connection_pool: Optional[psycopg2.pool.SimpleConnectionPool] = None


def init_db_pool(minconn=1, maxconn=10):
    """Initialiser le pool de connexions PostgreSQL."""
    global _connection_pool
    try:
        _connection_pool = psycopg2.pool.SimpleConnectionPool(
            minconn,
            maxconn,
            **DB_CONFIG
        )
        print(f"✅ Pool de connexions PostgreSQL initialisé: {minconn}-{maxconn} connexions")
        return True
    except Exception as e:
        print(f"❌ Erreur lors de l'initialisation du pool PostgreSQL: {e}")
        return False


@contextmanager
def get_db_connection():
    """Context manager pour obtenir une connexion depuis le pool."""
    global _connection_pool
    
    if _connection_pool is None:
        init_db_pool()
    
    conn = None
    try:
        conn = _connection_pool.getconn()
        yield conn
    except Exception as e:
        if conn:
            conn.rollback()
        print(f"❌ Erreur de connexion PostgreSQL: {e}")
        raise
    finally:
        if conn:
            _connection_pool.putconn(conn)


def test_connection() -> bool:
    """Tester la connexion à la base de données."""
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
                result = cur.fetchone()
                print("✅ Connexion PostgreSQL réussie")
                return True
    except Exception as e:
        print(f"❌ Erreur de connexion PostgreSQL: {e}")
        return False


def get_contacts_by_uuid_from(uuid_from: str) -> List[Dict]:
    """
    Récupérer tous les contacts pour un UUID (bracelet) source donné.
    
    Args:
        uuid_from: UUID du bracelet source (correspond au from_hash du QR code)
    
    Returns:
        Liste de dictionnaires contenant les informations de contact
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                # Utiliser le schéma esp32
                cur.execute("SET search_path TO esp32, public;")
                
                # Normaliser l'UUID (enlever les ":" si présent, convertir en minuscules)
                uuid_normalized = uuid_from.replace(':', '').lower()
                
                query = """
                    SELECT 
                        c.contact_id,
                        c.zone_id,
                        c.uuid_from,
                        c.uuid_to,
                        c.mac_from,
                        c.mac_to,
                        c.rssi,
                        c.distance_m,
                        c.ts,
                        z.nom as zone_nom,
                        z.emplacement as zone_emplacement,
                        (
                            SELECT 
                                json_build_object(
                                    'temp', m.temp,
                                    'humi', m.humi,
                                    'co2', m.co2,
                                    'pm25', m.pm25,
                                    'ts', m.ts
                                )
                            FROM mesures m
                            WHERE m.zone_id = c.zone_id
                                AND m.ts <= c.ts
                                AND m.ts >= c.ts - INTERVAL '30 minutes'
                            ORDER BY ABS(EXTRACT(EPOCH FROM (m.ts - c.ts)))
                            LIMIT 1
                        ) as environmental_data
                    FROM contacts c
                    LEFT JOIN zones z ON c.zone_id = z.zone_id
                    WHERE c.uuid_from = %s OR REPLACE(LOWER(c.uuid_from), ':', '') = %s
                    ORDER BY c.ts DESC
                """
                
                cur.execute(query, (uuid_normalized, uuid_normalized))
                results = cur.fetchall()
                
                # Convertir les résultats en liste de dictionnaires
                contacts = []
                for row in results:
                    contact = dict(row)
                    # Convertir les types datetime en string
                    if contact.get('ts'):
                        contact['ts'] = contact['ts'].isoformat()
                    # Utiliser uuid_from/uuid_to comme identifiants principaux
                    if not contact.get('uuid_from') and contact.get('mac_from'):
                        # Fallback: convertir MAC en UUID si uuid_from n'existe pas
                        contact['uuid_from'] = contact['mac_from'].replace(':', '').lower()
                    if not contact.get('uuid_to') and contact.get('mac_to'):
                        contact['uuid_to'] = contact['mac_to'].replace(':', '').lower()
                    
                    # Traiter les données environnementales (JSON)
                    if contact.get('environmental_data'):
                        env_data = contact['environmental_data']
                        # Si c'est une chaîne JSON, la parser
                        if isinstance(env_data, str):
                            try:
                                import json as json_module
                                env_data = json_module.loads(env_data)
                                contact['environmental_data'] = env_data
                            except:
                                contact['environmental_data'] = {}
                        # Convertir les timestamps dans les données environnementales
                        if isinstance(env_data, dict) and env_data.get('ts'):
                            if hasattr(env_data['ts'], 'isoformat'):
                                env_data['ts'] = env_data['ts'].isoformat()
                            else:
                                env_data['ts'] = str(env_data['ts'])
                    
                    contacts.append(contact)
                
                print(f"✅ {len(contacts)} contacts trouvés pour UUID: {uuid_normalized[:16]}...")
                return contacts
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des contacts: {e}")
        return []


def get_contacts_by_mac_from(mac_from: str) -> List[Dict]:
    """
    Récupérer tous les contacts pour un MAC address source donné (déprécié, utiliser get_contacts_by_uuid_from).
    
    Args:
        mac_from: Adresse MAC source (format: XX:XX:XX:XX:XX:XX)
    
    Returns:
        Liste de dictionnaires contenant les informations de contact
    """
    # Convertir MAC en UUID et utiliser la nouvelle fonction
    uuid_from = mac_from.replace(':', '').lower()
    return get_contacts_by_uuid_from(uuid_from)


def get_all_contacts(limit: int = 100) -> List[Dict]:
    """
    Récupérer tous les contacts (limité).
    
    Args:
        limit: Nombre maximum de contacts à récupérer
    
    Returns:
        Liste de dictionnaires contenant les informations de contact
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                # Utiliser le schéma esp32
                cur.execute("SET search_path TO esp32, public;")
                
                query = """
                    SELECT 
                        c.contact_id,
                        c.zone_id,
                        c.uuid_from,
                        c.uuid_to,
                        c.mac_from,
                        c.mac_to,
                        c.rssi,
                        c.distance_m,
                        c.ts,
                        z.nom as zone_nom,
                        z.emplacement as zone_emplacement
                    FROM contacts c
                    LEFT JOIN zones z ON c.zone_id = z.zone_id
                    ORDER BY c.ts DESC
                    LIMIT %s
                """
                
                cur.execute(query, (limit,))
                results = cur.fetchall()
                
                # Convertir les résultats en liste de dictionnaires
                contacts = []
                for row in results:
                    contact = dict(row)
                    # Convertir les types datetime en string
                    if contact.get('ts'):
                        contact['ts'] = contact['ts'].isoformat()
                    # Utiliser uuid_from/uuid_to comme identifiants principaux
                    if not contact.get('uuid_from') and contact.get('mac_from'):
                        # Fallback: convertir MAC en UUID si uuid_from n'existe pas
                        contact['uuid_from'] = contact['mac_from'].replace(':', '').lower()
                    if not contact.get('uuid_to') and contact.get('mac_to'):
                        contact['uuid_to'] = contact['mac_to'].replace(':', '').lower()
                    contacts.append(contact)
                
                print(f"✅ {len(contacts)} contacts récupérés")
                return contacts
    except Exception as e:
        print(f"❌ Erreur lors de la récupération de tous les contacts: {e}")
        return []


def get_contact_by_id(contact_id: int) -> Optional[Dict]:
    """
    Récupérer un contact par son ID.
    
    Args:
        contact_id: ID du contact
    
    Returns:
        Dictionnaire contenant les informations du contact ou None
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                # Utiliser le schéma esp32
                cur.execute("SET search_path TO esp32, public;")
                
                query = """
                    SELECT 
                        c.contact_id,
                        c.zone_id,
                        c.mac_from,
                        c.mac_to,
                        c.rssi,
                        c.distance_m,
                        c.ts,
                        z.nom as zone_nom,
                        z.emplacement as zone_emplacement
                    FROM contacts c
                    LEFT JOIN zones z ON c.zone_id = z.zone_id
                    WHERE c.contact_id = %s
                """
                
                cur.execute(query, (contact_id,))
                result = cur.fetchone()
                
                if result:
                    contact = dict(result)
                    # Convertir les types datetime en string
                    if contact.get('ts'):
                        contact['ts'] = contact['ts'].isoformat()
                    # Utiliser uuid_from/uuid_to comme identifiants principaux
                    if not contact.get('uuid_from') and contact.get('mac_from'):
                        # Fallback: convertir MAC en UUID si uuid_from n'existe pas
                        contact['uuid_from'] = contact['mac_from'].replace(':', '').lower()
                    if not contact.get('uuid_to') and contact.get('mac_to'):
                        contact['uuid_to'] = contact['mac_to'].replace(':', '').lower()
                    return contact
                
                return None
    except Exception as e:
        print(f"❌ Erreur lors de la récupération du contact {contact_id}: {e}")
        return None


def get_zones() -> List[Dict]:
    """
    Récupérer toutes les zones.
    
    Returns:
        Liste de dictionnaires contenant les informations des zones
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                # Utiliser le schéma esp32
                cur.execute("SET search_path TO esp32, public;")
                
                query = """
                    SELECT 
                        zone_id,
                        nom,
                        emplacement,
                        mac
                    FROM zones
                    ORDER BY nom
                """
                
                cur.execute(query)
                results = cur.fetchall()
                
                zones = [dict(row) for row in results]
                print(f"✅ {len(zones)} zones récupérées")
                return zones
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des zones: {e}")
        return []


def get_measures_by_zone(zone_id: int, limit: int = 100) -> List[Dict]:
    """
    Récupérer les mesures environnementales pour une zone.
    
    Args:
        zone_id: ID de la zone
        limit: Nombre maximum de mesures à récupérer
    
    Returns:
        Liste de dictionnaires contenant les mesures
    """
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                # Utiliser le schéma esp32
                cur.execute("SET search_path TO esp32, public;")
                
                query = """
                    SELECT 
                        mesure_id,
                        zone_id,
                        temp,
                        humi,
                        co2,
                        pm25,
                        ts
                    FROM mesures
                    WHERE zone_id = %s
                    ORDER BY ts DESC
                    LIMIT %s
                """
                
                cur.execute(query, (zone_id, limit))
                results = cur.fetchall()
                
                measures = []
                for row in results:
                    measure = dict(row)
                    # Convertir les types datetime en string
                    if measure.get('ts'):
                        measure['ts'] = measure['ts'].isoformat()
                    measures.append(measure)
                
                print(f"✅ {len(measures)} mesures récupérées pour zone {zone_id}")
                return measures
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des mesures: {e}")
        return []


def get_patients_positifs(limit: int = 100) -> List[Dict]:
    """Récupérer tous les patients positifs."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute("""
                    SELECT * FROM patients_positifs
                    ORDER BY date_detection DESC
                    LIMIT %s
                """, (limit,))
                results = cur.fetchall()
                patients = []
                for row in results:
                    patient = dict(row)
                    if patient.get('date_detection'):
                        patient['date_detection'] = patient['date_detection'].isoformat()
                    if patient.get('date_test_positif'):
                        patient['date_test_positif'] = patient['date_test_positif'].isoformat()
                    if patient.get('created_at'):
                        patient['created_at'] = patient['created_at'].isoformat()
                    patients.append(patient)
                return patients
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des patients positifs: {e}")
        return []


def get_contacts_risque(limit: int = 100, niveau: Optional[str] = None) -> List[Dict]:
    """Récupérer les contacts à risque."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                if niveau:
                    cur.execute("""
                        SELECT cr.*, z.nom as zone_nom
                        FROM contacts_risque cr
                        LEFT JOIN zones z ON cr.zone_id = z.zone_id
                        WHERE cr.niveau_risque = %s
                        ORDER BY cr.score_risque DESC, cr.date_contact DESC
                        LIMIT %s
                    """, (niveau, limit))
                else:
                    cur.execute("""
                        SELECT cr.*, z.nom as zone_nom
                        FROM contacts_risque cr
                        LEFT JOIN zones z ON cr.zone_id = z.zone_id
                        ORDER BY cr.score_risque DESC, cr.date_contact DESC
                        LIMIT %s
                    """, (limit,))
                results = cur.fetchall()
                contacts = []
                for row in results:
                    contact = dict(row)
                    for date_field in ['date_contact', 'date_notification', 'date_test', 'created_at', 'updated_at']:
                        if contact.get(date_field):
                            contact[date_field] = contact[date_field].isoformat()
                    contacts.append(contact)
                return contacts
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des contacts à risque: {e}")
        return []


def get_alertes(statut: Optional[str] = None, limit: int = 100) -> List[Dict]:
    """Récupérer les alertes."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                if statut:
                    cur.execute("""
                        SELECT a.*, z.nom as zone_nom
                        FROM alertes a
                        LEFT JOIN zones z ON a.zone_id = z.zone_id
                        WHERE a.statut = %s
                        ORDER BY a.date_debut DESC
                        LIMIT %s
                    """, (statut, limit))
                else:
                    cur.execute("""
                        SELECT a.*, z.nom as zone_nom
                        FROM alertes a
                        LEFT JOIN zones z ON a.zone_id = z.zone_id
                        ORDER BY a.date_debut DESC
                        LIMIT %s
                    """, (limit,))
                results = cur.fetchall()
                alertes = []
                for row in results:
                    alerte = dict(row)
                    for date_field in ['date_debut', 'date_fin', 'created_at']:
                        if alerte.get(date_field):
                            alerte[date_field] = alerte[date_field].isoformat()
                    alertes.append(alerte)
                return alertes
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des alertes: {e}")
        return []


def get_notifications(uuid_bracelet: Optional[str] = None, lu: Optional[bool] = None, limit: int = 100) -> List[Dict]:
    """Récupérer les notifications."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                query = "SELECT * FROM notifications WHERE 1=1"
                params = []
                
                if uuid_bracelet:
                    query += " AND uuid_bracelet = %s"
                    params.append(uuid_bracelet)
                if lu is not None:
                    query += " AND lu = %s"
                    params.append(lu)
                
                query += " ORDER BY date_envoi DESC LIMIT %s"
                params.append(limit)
                
                cur.execute(query, params)
                results = cur.fetchall()
                notifications = []
                for row in results:
                    notif = dict(row)
                    for date_field in ['date_envoi', 'date_lecture', 'created_at']:
                        if notif.get(date_field):
                            notif[date_field] = notif[date_field].isoformat()
                    notifications.append(notif)
                return notifications
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des notifications: {e}")
        return []


def get_alertes_for_bracelet(uuid_bracelet: str, limit: int = 50) -> List[Dict]:
    """Récupérer les alertes pertinentes pour un bracelet (ciblées ou générales)."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute(
                    """
                    SELECT
                        a.alerte_id,
                        a.titre,
                        a.message,
                        a.type_alerte,
                        a.niveau_urgence,
                        a.maladie,
                        a.zone_id,
                        z.nom AS zone_nom,
                        a.uuid_cible,
                        a.date_debut,
                        a.date_fin,
                        a.statut,
                        a.created_at,
                        n.notification_id,
                        n.lu AS notification_lue,
                        n.date_envoi AS notification_date_envoi,
                        n.date_lecture AS notification_date_lecture
                    FROM alertes a
                    LEFT JOIN zones z ON a.zone_id = z.zone_id
                    LEFT JOIN notifications n
                        ON n.alerte_id = a.alerte_id
                        AND n.uuid_bracelet = %s
                    WHERE
                        (a.uuid_cible IS NULL OR a.uuid_cible = %s)
                        AND (a.statut = 'active' OR a.date_fin IS NULL OR a.date_fin >= NOW())
                    ORDER BY a.date_debut DESC
                    LIMIT %s
                    """,
                    (uuid_bracelet, uuid_bracelet, limit),
                )
                results = cur.fetchall()
                alertes: List[Dict] = []
                for row in results:
                    alerte = dict(row)
                    for date_field in [
                        "date_debut",
                        "date_fin",
                        "created_at",
                        "notification_date_envoi",
                        "notification_date_lecture",
                    ]:
                        if alerte.get(date_field):
                            alerte[date_field] = alerte[date_field].isoformat()
                    alerte["est_personnalisee"] = bool(alerte.get("uuid_cible"))
                    alerte["notification_lue"] = bool(alerte.get("notification_lue"))
                    alertes.append(alerte)
                return alertes
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des alertes utilisateur: {e}")
        return []


def mark_notification_as_read(notification_id: int, uuid_bracelet: str) -> bool:
    """Marquer une notification comme lue pour un bracelet donné."""
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute(
                    """
                    UPDATE notifications
                    SET lu = TRUE,
                        date_lecture = NOW()
                    WHERE notification_id = %s
                      AND uuid_bracelet = %s
                    RETURNING notification_id;
                    """,
                    (notification_id, uuid_bracelet),
                )
                updated = cur.fetchone()
                if updated:
                    conn.commit()
                    return True
                return False
    except Exception as e:
        print(f"❌ Erreur lors de la mise à jour de la notification: {e}")
        return False


def get_conseils(actif: bool = True, limit: int = 100) -> List[Dict]:
    """Récupérer les conseils périodiques."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute("""
                    SELECT * FROM conseils_periodiques
                    WHERE actif = %s
                    ORDER BY priorite DESC, created_at DESC
                    LIMIT %s
                """, (actif, limit))
                results = cur.fetchall()
                conseils = []
                for row in results:
                    conseil = dict(row)
                    for date_field in ['date_debut', 'date_fin', 'created_at']:
                        if conseil.get(date_field):
                            conseil[date_field] = conseil[date_field].isoformat()
                    conseils.append(conseil)
                return conseils
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des conseils: {e}")
        return []


def get_statistiques_journalieres(days: int = 30) -> List[Dict]:
    """Récupérer les statistiques journalières."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute("""
                    SELECT * FROM statistiques_journalieres
                    ORDER BY date_stat DESC
                    LIMIT %s
                """, (days,))
                results = cur.fetchall()
                stats = []
                for row in results:
                    stat = dict(row)
                    if stat.get('date_stat'):
                        stat['date_stat'] = stat['date_stat'].isoformat()
                    if stat.get('created_at'):
                        stat['created_at'] = stat['created_at'].isoformat()
                    stats.append(stat)
                return stats
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des statistiques: {e}")
        return []


def get_dashboard_stats() -> Dict:
    """Récupérer les statistiques du dashboard."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                
                # Compter les patients positifs
                cur.execute("SELECT COUNT(*) as count FROM patients_positifs WHERE statut = 'actif';")
                patients_actifs = cur.fetchone()['count']
                
                cur.execute("SELECT COUNT(*) as count FROM patients_positifs;")
                patients_total = cur.fetchone()['count']
                
                # Compter les contacts à risque
                cur.execute("SELECT COUNT(*) as count FROM contacts_risque;")
                contacts_risque_total = cur.fetchone()['count']
                
                cur.execute("SELECT COUNT(*) as count FROM contacts_risque WHERE niveau_risque = 'critique';")
                contacts_critiques = cur.fetchone()['count']
                
                # Compter les alertes actives
                cur.execute("SELECT COUNT(*) as count FROM alertes WHERE statut = 'active';")
                alertes_actives = cur.fetchone()['count']
                
                # Compter les notifications non lues
                cur.execute("SELECT COUNT(*) as count FROM notifications WHERE lu = FALSE;")
                notifications_non_lues = cur.fetchone()['count']
                
                # Compter les zones
                cur.execute("SELECT COUNT(*) as count FROM zones;")
                zones_total = cur.fetchone()['count']
                
                return {
                    'patients_actifs': patients_actifs,
                    'patients_total': patients_total,
                    'contacts_risque_total': contacts_risque_total,
                    'contacts_critiques': contacts_critiques,
                    'alertes_actives': alertes_actives,
                    'notifications_non_lues': notifications_non_lues,
                    'zones_total': zones_total,
                    'timestamp': datetime.now().isoformat()
                }
    except Exception as e:
        print(f"❌ Erreur lors de la récupération des stats dashboard: {e}")
        return {}


def get_zone_summary(time_window_minutes: int = 15) -> List[Dict]:
    """Résumé anti-foule + environnement pour chaque zone."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")

                cur.execute("""
                    WITH contacts_recent AS (
                        SELECT 
                            c.zone_id,
                            COALESCE(c.uuid_from, REPLACE(c.mac_from, ':' , '')) AS visitor_id,
                            c.distance_m,
                            c.ts
                        FROM contacts c
                        WHERE c.zone_id IS NOT NULL
                          AND c.ts >= NOW() - INTERVAL %s
                    )
                    SELECT 
                        z.zone_id,
                        z.nom,
                        z.emplacement,
                        COUNT(DISTINCT contacts_recent.visitor_id) AS people_count,
                        AVG(contacts_recent.distance_m) AS avg_distance,
                        MAX(contacts_recent.ts) AS last_contact
                    FROM zones z
                    LEFT JOIN contacts_recent ON contacts_recent.zone_id = z.zone_id
                    GROUP BY z.zone_id, z.nom, z.emplacement
                    ORDER BY z.nom;
                """, (f"{time_window_minutes} minutes",))
                occupancy_rows = cur.fetchall()

                cur.execute("""
                    SELECT DISTINCT ON (m.zone_id)
                        m.zone_id,
                        m.temp,
                        m.humi,
                        m.co2,
                        m.pm25,
                        m.ts
                    FROM mesures m
                    ORDER BY m.zone_id, m.ts DESC;
                """)
                measure_rows = cur.fetchall()
                latest_measures = {
                    row['zone_id']: {
                        'temp': row['temp'],
                        'humi': row['humi'],
                        'co2': row['co2'],
                        'pm25': row['pm25'],
                        'ts': row['ts'].isoformat() if row.get('ts') else None
                    }
                    for row in measure_rows
                }

                summary = []
                for row in occupancy_rows:
                    zone_data = dict(row)
                    if zone_data.get('last_contact'):
                        zone_data['last_contact'] = zone_data['last_contact'].isoformat()
                    metrics = latest_measures.get(zone_data['zone_id'])
                    zone_data['environment'] = metrics or {}
                    people_count = zone_data.get('people_count') or 0
                    if people_count >= 20:
                        level = 'critique'
                    elif people_count >= 12:
                        level = 'élevé'
                    elif people_count >= 6:
                        level = 'modéré'
                    elif people_count >= 1:
                        level = 'faible'
                    else:
                        level = 'vide'
                    zone_data['crowd_level'] = level
                    summary.append(zone_data)
                return summary
    except Exception as e:
        print(f"❌ Erreur lors de la récupération du résumé des zones: {e}")
        return []


def create_public_notification(
    admin_id: str,
    titre: str,
    message: str,
    type_notification: str = 'general',
    audience: str = 'ALL_USERS',
    zone_id: Optional[int] = None
) -> Dict:
    """Créer une notification publique non chiffrée."""
    target_uuid = audience or 'ALL_USERS'
    if audience.upper().startswith('ZONE') and zone_id:
        target_uuid = f"ZONE_{zone_id}"
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute("""
                    INSERT INTO notifications (uuid_bracelet, type_notification, titre, message, lu)
                    VALUES (%s, %s, %s, %s, FALSE)
                    RETURNING notification_id, date_envoi;
                """, (target_uuid, type_notification, titre, message))
                record = cur.fetchone()
                conn.commit()
                return {
                    "notification_id": record['notification_id'],
                    "uuid_bracelet": target_uuid,
                    "titre": titre,
                    "message": message,
                    "type_notification": type_notification,
                    "admin_id": admin_id,
                    "date_envoi": record['date_envoi'].isoformat() if record and record.get('date_envoi') else None
                }
    except Exception as e:
        print(f"❌ Erreur lors de la création d'une notification publique: {e}")
        raise


def create_public_conseil(
    admin_id: str,
    titre: str,
    contenu: str,
    categorie: str = 'general',
    frequence: str = 'quotidien',
    priorite: int = 5,
    actif: bool = True
) -> Dict:
    """Créer un conseil public."""
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute("""
                    INSERT INTO conseils_periodiques (titre, contenu, categorie, frequence, priorite, admin_id, actif)
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    RETURNING conseil_id, created_at;
                """, (titre, contenu, categorie, frequence, priorite, admin_id, actif))
                record = cur.fetchone()
                conn.commit()
                return {
                    "conseil_id": record['conseil_id'],
                    "titre": titre,
                    "contenu": contenu,
                    "categorie": categorie,
                    "frequence": frequence,
                    "priorite": priorite,
                    "admin_id": admin_id,
                    "actif": actif,
                    "created_at": record['created_at'].isoformat() if record and record.get('created_at') else None
                }
    except Exception as e:
        print(f"❌ Erreur lors de la création d'un conseil: {e}")
        raise

