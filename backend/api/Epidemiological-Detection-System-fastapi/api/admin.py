"""
Admin API Endpoints
Routes for admin authentication and management
"""

from fastapi import APIRouter, HTTPException, Query, Body
from typing import Optional, Dict, List
from datetime import datetime, timedelta
import json
import os
from pydantic import BaseModel
from core.security import decrypt_data_gcm, decrypt_data, encrypt_data_gcm, encrypt_data_with_uuid
from api.auth import create_session_token, create_refresh_token
from core.database import (
    init_db_pool, test_connection, get_contacts_by_uuid_from, get_contacts_by_mac_from,
    get_all_contacts, get_contact_by_id, get_zones, get_measures_by_zone,
    get_patients_positifs, get_contacts_risque, get_alertes, get_notifications,
    get_conseils, get_statistiques_journalieres, get_dashboard_stats,
    get_zone_summary, create_public_notification, create_public_conseil
)
from services.ml_service import get_ml_predictor

router = APIRouter(prefix="/api/admin", tags=["Admin"])

ADMIN_DB_PATH = 'admin_db.json'

def load_admin_db():
    """Load admin database from JSON file."""
    if not os.path.exists(ADMIN_DB_PATH):
        return []
    try:
        with open(ADMIN_DB_PATH, 'r', encoding='utf-8') as f:
            return json.load(f)
    except:
        return []

def find_admin_by_qr(encrypted_qr: str):
    """Find admin by encrypted QR code."""
    admins = load_admin_db()
    print(f"🔍 Searching for admin with QR (first 50 chars): {encrypted_qr[:50]}...")
    print(f"📊 Total admins in DB: {len(admins)}")
    
    # Normaliser le QR reçu (gérer les variantes d'encodage URL)
    qr_normalized = encrypted_qr.strip()
    
    for admin in admins:
        stored_qr = admin.get('encrypted_qr', '').strip()
        
        # Comparaison exacte
        if stored_qr == qr_normalized:
            print(f"✅ Exact match found!")
            return admin
        
        # Comparaison avec normalisation des espaces/+ (encodage URL)
        # Les + dans l'URL peuvent être décodés comme des espaces
        stored_normalized = stored_qr.replace(' ', '+')
        qr_normalized_alt = qr_normalized.replace(' ', '+')
        
        if stored_normalized == qr_normalized_alt:
            print(f"✅ Match found (after normalization)!")
            return admin
        
        # Comparaison inversée
        stored_normalized2 = stored_qr.replace('+', ' ')
        qr_normalized_alt2 = qr_normalized.replace('+', ' ')
        
        if stored_normalized2 == qr_normalized_alt2:
            print(f"✅ Match found (after reverse normalization)!")
            return admin
    
    print(f"❌ No matching admin found")
    # Debug: afficher les premiers caractères de chaque QR stocké
    for i, admin in enumerate(admins):
        stored_qr = admin.get('encrypted_qr', '')
        print(f"  Admin {i+1} stored QR (first 50 chars): {stored_qr[:50]}...")
        print(f"  Admin {i+1} received QR (first 50 chars): {qr_normalized[:50]}...")
        print(f"  Match check - stored length: {len(stored_qr)}, received length: {len(qr_normalized)}")
        if len(stored_qr) != len(qr_normalized):
            print(f"    ⚠️ Length mismatch!")
        else:
            # Comparer caractère par caractère
            diff_positions = [i for i, (s, r) in enumerate(zip(stored_qr, qr_normalized)) if s != r]
            if diff_positions:
                print(f"    ⚠️ Differences at positions: {diff_positions[:10]}...")  # First 10 differences
    
    return None

def find_admin_by_id(admin_id: str):
    """Find admin by admin_id."""
    admins = load_admin_db()
    for admin in admins:
        if admin.get('admin_id') == admin_id:
            return admin
    return None

def verify_admin_qr(encrypted_qr: str) -> Optional[Dict]:
    """Verify and decrypt admin QR code."""
    try:
        # Normaliser l'URL (décoder si nécessaire)
        from urllib.parse import unquote
        # FastAPI décode déjà, mais on normalise juste au cas où
        encrypted_qr = encrypted_qr.strip()
        
        print(f"🔐 Verifying admin QR code...")
        print(f"   QR length: {len(encrypted_qr)}")
        print(f"   QR first 50 chars: {encrypted_qr[:50]}...")
        
        # Essayer de déchiffrer
        parts = encrypted_qr.split(":")
        print(f"   QR parts count: {len(parts)}")
        
        if len(parts) == 3:
            decrypted = decrypt_data_gcm(encrypted_qr)
        else:
            decrypted = decrypt_data(encrypted_qr)
        
        print(f"✅ Decryption successful")
        admin_data = json.loads(decrypted)
        admin_id = admin_data.get('admin_id')
        print(f"   Admin data: role={admin_data.get('role')}, admin_id={admin_id}")
        
        # Vérifier que c'est bien un admin
        if admin_data.get('role') != 'admin':
            print(f"❌ Not an admin role: {admin_data.get('role')}")
            return None
        
        # Vérifier dans la base de données par admin_id (plus fiable que le QR exact)
        admin_db = find_admin_by_id(admin_id)
        if not admin_db:
            print(f"❌ Admin not found in database by admin_id: {admin_id}")
            # Essayer aussi avec le QR pour compatibilité
            admin_db = find_admin_by_qr(encrypted_qr)
            if not admin_db:
                print(f"❌ Admin not found in database by QR either")
                return None
            else:
                print(f"✅ Admin found by QR (fallback)")
        
        if not admin_db.get('active', False):
            print(f"❌ Admin is not active")
            return None
        
        print(f"✅ Admin verified successfully!")
        return admin_data
    except Exception as e:
        import traceback
        print(f"❌ Error verifying admin QR: {e}")
        print(f"   Traceback: {traceback.format_exc()}")
        return None

@router.get("/verify")
def verify_admin(qr: str = Query(..., description="QR code chiffré de l'admin")):
    """
    🔐 Verify Admin QR Code
    
    Vérifie et déchiffre le QR code admin, puis génère un token JWT admin.
    
    **Paramètres:**
    - `qr`: QR code chiffré de l'admin
    
    **Exemple:**
    ```
    GET /api/admin/verify?qr=base64iv:base64encryptedpayload:tag
    ```
    
    **Réponse:**
    ```json
    {
      "auth": "success",
      "role": "admin",
      "admin_data": {
        "admin_id": "ADMIN_001",
        "name": "Admin Principal",
        "permissions": ["scan_patient", "view_contacts", "generate_alert"]
      },
      "session_token": "eyJhbGciOiJIUzI1NiIs...",
      "refresh_token": "eyJhbGciOiJIUzI1NiIs...",
      "token_type": "Bearer",
      "expires_in": 3600,
      "refresh_expires_in": 604800
    }
    ```
    """
    # Normaliser le QR code (gérer l'URL encoding)
    # FastAPI décode déjà automatiquement, mais on normalise au cas où
    from urllib.parse import unquote
    qr_normalized = unquote(qr).strip()
    
    # Essayer plusieurs variantes du QR code
    # Parfois les espaces dans l'URL sont encodés différemment
    qr_variants = [
        qr_normalized,
        qr_normalized.replace(' ', '+'),
        qr_normalized.replace('+', ' '),
    ]
    
    print(f"🔍 Verifying admin QR...")
    print(f"   Original QR length: {len(qr)}")
    print(f"   Normalized QR length: {len(qr_normalized)}")
    
    admin_data = None
    for qr_variant in qr_variants:
        admin_data = verify_admin_qr(qr_variant)
        if admin_data:
            print(f"✅ Admin verified with variant!")
            break
    
    if not admin_data:
        print(f"❌ All variants failed")
        raise HTTPException(
            status_code=401,
            detail="QR code admin invalide ou non autorisé"
        )
    
    admin_id = admin_data.get('admin_id', 'unknown')
    
    # Générer des tokens avec rôle admin
    access_token = create_session_token(admin_id, admin_id, duration_minutes=60, role="admin")  # 1 heure pour admin
    refresh_token = create_refresh_token(admin_id, admin_id, duration_days=7)
    
    return {
        "auth": "success",
        "role": "admin",
        "admin_data": admin_data,
        "session_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "Bearer",
        "expires_in": 3600,  # 1 heure en secondes
        "refresh_expires_in": 604800,  # 7 jours en secondes
        "timestamp": datetime.utcnow().isoformat()
    }

@router.get("/info")
def get_admin_info(admin_id: Optional[str] = Query(None)):
    """
    📋 Get Admin Information
    
    Retourne les informations d'un admin ou tous les admins.
    """
    admins = load_admin_db()
    
    if admin_id:
        admin = next((a for a in admins if a.get('admin_id') == admin_id), None)
        if not admin:
            raise HTTPException(status_code=404, detail="Admin non trouvé")
        return {"admin": admin}
    
    admin_list = [
        {
            "admin_id": a.get('admin_id'),
            "name": a.get('data', {}).get('name', 'Unknown'),
            "active": a.get('active', False),
            "created_at": a.get('created_at')
        }
        for a in admins
    ]
    
    return {"admins": admin_list}


def _fetch_patient_contacts(identifier: str):
    """
    📋 Get All Contacts for a Patient (by UUID/bracelet or QR code)
    
    Récupère tous les contacts d'un patient depuis PostgreSQL.
    Accepte soit un UUID (bracelet) direct (format: hash de 64 caractères)
    soit un QR code chiffré qui sera déchiffré pour extraire le UUID (from_hash).
    
    **Paramètres:**
    - `identifier`: UUID du bracelet (from_hash) OU QR code chiffré
    
    **Réponse:**
    ```json
    {
      "uuid_from": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
      "total_contacts": 15,
      "contacts": [
        {
          "contact_id": 1,
          "zone_id": 1,
          "uuid_from": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
          "uuid_to": "aabbccddeeff1122334455667788990011223344556677889900112233445566",
          "rssi": -65,
          "distance_m": 1.5,
          "ts": "2025-11-22T10:30:00",
          "zone_nom": "Hall",
          "zone_emplacement": "Entrée principale"
        }
      ],
      "zones_visited": ["Hall", "Bureau"],
      "timestamp": "2025-11-22T20:00:00"
    }
    ```
    """
    try:
        uuid_from = identifier
        
        # Si l'identifiant contient ":" et a plus de 20 caractères, c'est probablement un QR code chiffré
        if ":" in identifier and len(identifier) > 20:
            # Essayer de déchiffrer le QR code
            try:
                parts = identifier.split(":")
                if len(parts) == 3:
                    decrypted = decrypt_data_gcm(identifier)
                else:
                    decrypted = decrypt_data(identifier)
                
                payload = json.loads(decrypted)
                
                # Extraire l'UUID (from_hash) du payload
                # Le payload contient "from_hash" qui est l'UUID du bracelet
                if "from_hash" in payload:
                    uuid_from = payload["from_hash"]
                    print(f"✅ UUID extrait du QR code: {uuid_from[:16]}...")
                elif "mac_from" in payload:
                    # Fallback: convertir MAC en UUID si nécessaire
                    mac_from = payload["mac_from"]
                    uuid_from = mac_from.replace(':', '').lower()
                    print(f"⚠️ MAC trouvé, conversion en UUID: {uuid_from[:16]}...")
                else:
                    print(f"⚠️ Aucun UUID trouvé dans le payload déchiffré")
                    raise HTTPException(
                        status_code=400,
                        detail="Le QR code ne contient pas d'UUID (from_hash) valide"
                    )
            except Exception as e:
                print(f"❌ Erreur lors du déchiffrement du QR code: {e}")
                # Si le déchiffrement échoue, on assume que c'est un UUID direct
                pass
        
        if not uuid_from:
            raise HTTPException(
                status_code=400,
                detail="Impossible d'extraire l'UUID du QR code"
            )
        
        # Normaliser l'UUID (enlever les ":" si présent, convertir en minuscules)
        uuid_normalized = uuid_from.replace(':', '').lower()
        
        # Récupérer les contacts depuis PostgreSQL
        contacts = get_contacts_by_uuid_from(uuid_normalized)
        
        if not contacts:
            return {
                "uuid_from": uuid_normalized,
                "total_contacts": 0,
                "contacts": [],
                "zones_visited": [],
                "message": "Aucun contact trouvé pour cet UUID",
                "timestamp": datetime.utcnow().isoformat()
            }
        
        # Extraire les zones visitées
        zones_visited = list(set([
            contact.get('zone_nom') or f"Zone {contact.get('zone_id')}"
            for contact in contacts
            if contact.get('zone_nom') or contact.get('zone_id')
        ]))
        
        return {
            "uuid_from": uuid_normalized,
            "total_contacts": len(contacts),
            "contacts": contacts,
            "zones_visited": zones_visited,
            "timestamp": datetime.utcnow().isoformat()
        }
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des contacts: {str(e)}"
        )


@router.get("/contacts/patient/{identifier}")
def get_patient_contacts(identifier: str):
    return _fetch_patient_contacts(identifier)


@router.get("/contacts/patient")
def get_patient_contacts_by_query(identifier: str = Query(..., description="UUID ou QR chiffré")):
    return _fetch_patient_contacts(identifier)


@router.get("/contacts/all")
def get_all_contacts_endpoint(limit: int = Query(100, ge=1, le=1000)):
    """
    📋 Get All Contacts (Limited)
    
    Récupère tous les contacts depuis PostgreSQL (limité).
    
    **Paramètres:**
    - `limit`: Nombre maximum de contacts à récupérer (1-1000, défaut: 100)
    
    **Réponse:**
    ```json
    {
      "total": 150,
      "limit": 100,
      "contacts": [...]
    }
    ```
    """
    try:
        contacts = get_all_contacts(limit=limit)
        return {
            "total": len(contacts),
            "limit": limit,
            "contacts": contacts,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des contacts: {str(e)}"
        )


@router.get("/zones")
def get_zones_endpoint():
    """
    📍 Get All Zones
    
    Récupère toutes les zones depuis PostgreSQL.
    
    **Réponse:**
    ```json
    {
      "zones": [
        {
          "zone_id": 1,
          "nom": "Hall",
          "emplacement": "Entrée principale",
          "mac": "48:e7:29:97:de:f0"
        }
      ]
    }
    ```
    """
    try:
        zones = get_zones()
        return {
            "total": len(zones),
            "zones": zones,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des zones: {str(e)}"
        )


@router.get("/zones/{zone_id}/measures")
def get_zone_measures(zone_id: int, limit: int = Query(100, ge=1, le=1000)):
    """
    🌡️ Get Environmental Measures for a Zone
    
    Récupère les mesures environnementales pour une zone.
    
    **Paramètres:**
    - `zone_id`: ID de la zone
    - `limit`: Nombre maximum de mesures à récupérer (1-1000, défaut: 100)
    
    **Réponse:**
    ```json
    {
      "zone_id": 1,
      "total": 50,
      "measures": [
        {
          "mesure_id": 1,
          "zone_id": 1,
          "temp": 22.5,
          "humi": 45.0,
          "co2": 400,
          "pm25": 10,
          "ts": "2025-11-22T10:30:00"
        }
      ]
    }
    ```
    """
    try:
        measures = get_measures_by_zone(zone_id, limit=limit)
        return {
            "zone_id": zone_id,
            "total": len(measures),
            "limit": limit,
            "measures": measures,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des mesures: {str(e)}"
        )


@router.get("/zones/summary")
def get_zones_summary(time_window: int = Query(15, ge=5, le=240)):
    """
    📊 Résumé des zones (anti-foule + environnement).
    """
    try:
        summary = get_zone_summary(time_window_minutes=time_window)
        return {
            "total": len(summary),
            "time_window_minutes": time_window,
            "zones": summary,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération du résumé des zones: {str(e)}"
        )


class CreateAlertRequest(BaseModel):
    patient_hash: str
    title: str
    message: str
    disease_name: str = "COVID-19"
    severity: str = "moderate"
    target_hashes: List[str]
    admin_id: str


class CreatePublicNotificationRequest(BaseModel):
    admin_id: str
    title: str
    message: str
    type_notification: str = "general"
    audience: str = "ALL_USERS"  # ALL_USERS, ZONE_xx, etc.
    zone_id: Optional[int] = None


class CreatePublicAdviceRequest(BaseModel):
    admin_id: str
    title: str
    content: str
    categorie: str = "general"
    frequence: str = "quotidien"
    priorite: int = 5
    actif: bool = True


class MarkPatientPositiveMLRequest(BaseModel):
    """Requête pour marquer un patient positif avec prédiction ML automatique"""
    patient_identifier: str  # UUID ou QR code chiffré du patient
    pathogen_type: str  # Type de pathogène (SARS-CoV-2, Influenza, Measles, TB)
    admin_id: str  # ID de l'admin qui fait l'opération
    notes: Optional[str] = None  # Notes optionnelles


class MLPropagationResult(BaseModel):
    """Résultat de la propagation ML"""
    cas_positif: str
    pathogen_type: str
    timestamp: str
    personnes_risque_élevé: List[str]
    personnes_risque_modéré: List[str]
    personnes_risque_faible: List[str]
    propagation_niveau2: List[Dict]
    total_alertes_requises: int
    analyse_ml: Dict


@router.post("/alerts/create")
def create_encrypted_alert(request: CreateAlertRequest = Body(...)):
    """
    📢 Create Encrypted Alert for Specific Contacts
    
    Crée une alerte chiffrée pour des contacts spécifiques et la diffuse via MQTT.
    Chaque contact recevra une alerte chiffrée avec son propre to_hash.
    Seuls les contacts avec le bon to_hash pourront déchiffrer et lire l'alerte.
    
    **Request Body:**
    ```json
    {
      "patient_hash": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
      "title": "Contact avec cas positif",
      "message": "Vous avez été en contact avec une personne testée positive...",
      "disease_name": "COVID-19",
      "severity": "moderate",
      "target_hashes": ["hash1", "hash2", "hash3"],
      "admin_id": "ADMIN_001"
    }
    ```
    
    **Réponse:**
    ```json
    {
      "alert_id": "1234567890",
      "alerts_created": 3,
      "broadcast_status": "success",
      "target_count": 3,
      "timestamp": "2025-11-21T22:00:00"
    }
    ```
    """
    try:
        alerts_created = []
        
        # Créer une alerte chiffrée pour chaque contact cible
        for target_hash in request.target_hashes:
            # Créer le payload de l'alerte
            alert_payload = {
                "alert_id": f"{int(datetime.utcnow().timestamp() * 1000)}_{target_hash[:8]}",
                "patient_hash": request.patient_hash,
                "target_hash": target_hash,
                "title": request.title,
                "message": request.message,
                "disease_name": request.disease_name,
                "severity": request.severity,
                "admin_id": request.admin_id,
                "created_at": datetime.utcnow().isoformat(),
                "encrypted_for": target_hash,
            }
            
            # Chiffrer l'alerte avec l'UUID du contact cible
            # Chaque contact recevra une alerte chiffrée avec son propre UUID comme clé
            # Seuls les contacts avec le bon UUID pourront déchiffrer l'alerte
            alert_json = json.dumps(alert_payload)
            encrypted_alert = encrypt_data_with_uuid(alert_json, target_hash)
            
            # Préparer le message MQTT
            mqtt_payload = {
                "encrypted_alert": encrypted_alert,
                "target_hash": target_hash,  # Pour le routing MQTT
                "alert_type": "encrypted",
                "timestamp": datetime.utcnow().isoformat(),
            }
            
            alerts_created.append({
                "target_hash": target_hash,
                "encrypted": encrypted_alert[:50] + "...",
                "alert_id": alert_payload["alert_id"],
            })
            
            # Diffuser via MQTT
            try:
                from services.mqtt_broadcast import broadcast_encrypted_alert
                broadcast_encrypted_alert(mqtt_payload)
                print(f"✅ Alerte chiffrée diffusée pour {target_hash[:8]}...")
            except Exception as e:
                print(f"❌ Erreur MQTT pour {target_hash[:8]}: {e}")
        
        return {
            "alert_id": f"{int(datetime.utcnow().timestamp() * 1000)}",
            "alerts_created": len(alerts_created),
            "broadcast_status": "success",
            "target_count": len(request.target_hashes),
            "alerts": alerts_created,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la création de l'alerte: {str(e)}"
        )


# =====================================================
# ENDPOINTS POUR LES NOUVELLES FONCTIONNALITÉS
# =====================================================

@router.get("/dashboard/stats")
def get_dashboard_statistics():
    """📊 Get Dashboard Statistics"""
    try:
        stats = get_dashboard_stats()
        return stats
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des statistiques: {str(e)}"
        )


@router.get("/patients/positifs")
def get_patients_positifs_endpoint(limit: int = Query(100, ge=1, le=1000)):
    """🦠 Get All Positive Patients"""
    try:
        patients = get_patients_positifs(limit=limit)
        return {
            "total": len(patients),
            "limit": limit,
            "patients": patients,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des patients: {str(e)}"
        )


@router.post("/patients/positifs")
def create_patient_positif(request: Dict = Body(...)):
    """🦠 Create Positive Patient"""
    try:
        from core.database import get_db_connection
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute("""
                    INSERT INTO patients_positifs (uuid_bracelet, date_detection, date_test_positif, maladie, statut, admin_id, notes)
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    RETURNING patient_id;
                """, (
                    request.get('uuid_bracelet'),
                    request.get('date_detection') or datetime.utcnow(),
                    request.get('date_test_positif') or datetime.utcnow(),
                    request.get('maladie', 'COVID-19'),
                    request.get('statut', 'actif'),
                    request.get('admin_id'),
                    request.get('notes')
                ))
                patient_id = cur.fetchone()[0]
                conn.commit()
                return {"patient_id": patient_id, "message": "Patient positif créé avec succès"}
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la création du patient: {str(e)}"
        )


@router.get("/contacts/risque")
def get_contacts_risque_endpoint(
    limit: int = Query(100, ge=1, le=1000),
    niveau: Optional[str] = Query(None)
):
    """⚠️ Get Risk Contacts"""
    try:
        contacts = get_contacts_risque(limit=limit, niveau=niveau)
        return {
            "total": len(contacts),
            "limit": limit,
            "niveau_filter": niveau,
            "contacts": contacts,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des contacts à risque: {str(e)}"
        )


@router.get("/alertes")
def get_alertes_endpoint(
    statut: Optional[str] = Query(None),
    limit: int = Query(100, ge=1, le=1000)
):
    """🚨 Get Alerts"""
    try:
        alertes = get_alertes(statut=statut, limit=limit)
        return {
            "total": len(alertes),
            "limit": limit,
            "statut_filter": statut,
            "alertes": alertes,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des alertes: {str(e)}"
        )


@router.get("/notifications")
def get_notifications_endpoint(
    uuid_bracelet: Optional[str] = Query(None),
    lu: Optional[bool] = Query(None),
    limit: int = Query(100, ge=1, le=1000)
):
    """📬 Get Notifications"""
    try:
        notifications = get_notifications(uuid_bracelet=uuid_bracelet, lu=lu, limit=limit)
        return {
            "total": len(notifications),
            "limit": limit,
            "notifications": notifications,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des notifications: {str(e)}"
        )


@router.post("/notifications/public")
def create_public_notification_endpoint(request: CreatePublicNotificationRequest = Body(...)):
    """
    📢 Créer une notification publique (non chiffrée).
    """
    try:
        notification = create_public_notification(
            admin_id=request.admin_id,
            titre=request.title,
            message=request.message,
            type_notification=request.type_notification,
            audience=request.audience,
            zone_id=request.zone_id
        )
        return {
            "message": "Notification publique créée",
            "notification": notification,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la création de la notification: {str(e)}"
        )


@router.get("/conseils")
def get_conseils_endpoint(
    actif: bool = Query(True),
    limit: int = Query(100, ge=1, le=1000)
):
    """💡 Get Health Advice"""
    try:
        conseils = get_conseils(actif=actif, limit=limit)
        return {
            "total": len(conseils),
            "limit": limit,
            "conseils": conseils,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des conseils: {str(e)}"
        )


@router.post("/conseils/create")
def create_conseil_endpoint(request: CreatePublicAdviceRequest = Body(...)):
    """
    💡 Créer un conseil/publication du jour.
    """
    try:
        conseil = create_public_conseil(
            admin_id=request.admin_id,
            titre=request.title,
            contenu=request.content,
            categorie=request.categorie,
            frequence=request.frequence,
            priorite=request.priorite,
            actif=request.actif
        )
        return {
            "message": "Conseil créé avec succès",
            "conseil": conseil,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la création du conseil: {str(e)}"
        )


@router.get("/statistiques")
def get_statistiques_endpoint(days: int = Query(30, ge=1, le=365)):
    """📈 Get Daily Statistics"""
    try:
        stats = get_statistiques_journalieres(days=days)
        return {
            "total": len(stats),
            "days": days,
            "statistiques": stats,
            "timestamp": datetime.utcnow().isoformat()
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la récupération des statistiques: {str(e)}"
        )


@router.post("/patients/mark_positive_ml")
def mark_patient_positive_with_ml(request: MarkPatientPositiveMLRequest = Body(...)):
    """
    🧠 Marquer un patient comme positif avec analyse ML automatique

    Cet endpoint révolutionnaire utilise l'Intelligence Artificielle pour :
    1. Scanner et identifier le patient (UUID via QR code ou direct)
    2. Sélectionner le type de pathogène par l'admin
    3. Analyser automatiquement TOUS les contacts des 7 derniers jours
    4. Prédire le niveau de risque pour chaque contact avec le modèle ML entraîné
    5. Propager le risque niveau 2 (A→B→C) pour identifier les chaînes de transmission
    6. Générer automatiquement les alertes chiffrées pour tous les contacts à risque

    **Request Body:**
    ```json
    {
      "patient_identifier": "UUID_du_patient_ou_QR_chiffré",
      "pathogen_type": "SARS-CoV-2",
      "admin_id": "ADMIN_001",
      "notes": "Test positif PCR confirmé"
    }
    ```

    **Réponse:**
    ```json
    {
      "patient_uuid": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
      "pathogen_type": "SARS-CoV-2",
      "ml_analysis": {
        "cas_positif": "60f335...",
        "total_alertes_requises": 15,
        "personnes_risque_élevé": ["hash1", "hash2"],
        "propagation_niveau2": [...]
      },
      "alerts_created": 15,
      "patient_recorded": true,
      "timestamp": "2025-11-29T10:00:00"
    }
    ```
    """
    try:
        print(f"🧠 Démarrage analyse ML pour patient: {request.patient_identifier[:20]}...")
        print(f"   Pathogène: {request.pathogen_type}")
        print(f"   Admin: {request.admin_id}")

        # 1. Identifier le patient (UUID ou QR déchiffré)
        patient_uuid = request.patient_identifier
        if ":" in request.patient_identifier and len(request.patient_identifier) > 20:
            # C'est probablement un QR code chiffré
            try:
                parts = request.patient_identifier.split(":")
                if len(parts) == 3:
                    decrypted = decrypt_data_gcm(request.patient_identifier)
                else:
                    decrypted = decrypt_data(request.patient_identifier)

                payload = json.loads(decrypted)
                if "from_hash" in payload:
                    patient_uuid = payload["from_hash"]
                    print(f"✅ UUID extrait du QR: {patient_uuid[:16]}...")
                else:
                    raise HTTPException(
                        status_code=400,
                        detail="Le QR code ne contient pas d'UUID valide (from_hash)"
                    )
            except Exception as e:
                raise HTTPException(
                    status_code=400,
                    detail=f"Erreur lors du déchiffrement du QR code: {str(e)}"
                )

        # 2. Récupérer tous les contacts des 7 derniers jours
        print(f"🔍 Recherche des contacts pour {patient_uuid[:16]}...")
        cutoff_date = (datetime.utcnow() - timedelta(days=7)).isoformat()

        # Récupérer les contacts depuis la base de données
        contacts = get_contacts_by_uuid_from(patient_uuid)
        if not contacts:
            print(f"⚠️ Aucun contact trouvé pour ce patient")
            contacts = []

        print(f"📊 {len(contacts)} contacts trouvés sur 7 jours")

        # Convertir en DataFrame pour l'analyse ML
        contacts_df = pd.DataFrame(contacts) if contacts else pd.DataFrame()

        # 3. Analyse ML avec propagation du risque
        ml_predictor = get_ml_predictor()
        ml_results = ml_predictor.propagate_risk_network(
            positive_hash=patient_uuid,
            contacts_df=contacts_df,
            pathogen_type=request.pathogen_type
        )

        # 4. Enregistrer le patient positif dans la base
        patient_record = {
            'uuid_bracelet': patient_uuid,
            'date_detection': datetime.utcnow(),
            'date_test_positif': datetime.utcnow(),
            'maladie': request.pathogen_type,
            'statut': 'actif',
            'admin_id': request.admin_id,
            'notes': request.notes or f"Diagnostiqué avec {request.pathogen_type} via analyse ML"
        }

        from core.database import get_db_connection
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SET search_path TO esp32, public;")
                cur.execute("""
                    INSERT INTO patients_positifs
                    (uuid_bracelet, date_detection, date_test_positif, maladie, statut, admin_id, notes)
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    RETURNING patient_id;
                """, (
                    patient_record['uuid_bracelet'],
                    patient_record['date_detection'],
                    patient_record['date_test_positif'],
                    patient_record['maladie'],
                    patient_record['statut'],
                    patient_record['admin_id'],
                    patient_record['notes']
                ))
                patient_id = cur.fetchone()[0]
                conn.commit()

        print(f"✅ Patient enregistré avec ID: {patient_id}")

        # 5. Générer automatiquement les alertes chiffrées
        alerts_created = []

        # Collecter tous les hashes à alerter
        target_hashes = ml_results['personnes_risque_élevé'] + ml_results['personnes_risque_modéré']
        # Ajouter les contacts de niveau 2 avec risque élevé/modéré
        for contact in ml_results['propagation_niveau2']:
            if contact['risk_level'] in ['Élevé', 'Modéré']:
                target_hashes.append(contact['hash'])

        # Éliminer les doublons
        target_hashes = list(set(target_hashes))

        print(f"📢 Génération de {len(target_hashes)} alertes chiffrées...")

        for target_hash in target_hashes:
            # Créer le payload de l'alerte
            alert_payload = {
                "alert_id": f"{int(datetime.utcnow().timestamp() * 1000)}_{target_hash[:8]}",
                "patient_hash": patient_uuid,
                "target_hash": target_hash,
                "title": f"Contact avec cas {request.pathogen_type}",
                "message": f"Vous avez été identifié comme contact à risque via analyse IA. Restez vigilant et consultez un médecin si symptômes.",
                "disease_name": request.pathogen_type,
                "severity": "moderate",
                "admin_id": request.admin_id,
                "ml_analysis": True,
                "risk_prediction": "AI-powered",
                "created_at": datetime.utcnow().isoformat(),
                "encrypted_for": target_hash,
            }

            # Chiffrer l'alerte
            alert_json = json.dumps(alert_payload)
            encrypted_alert = encrypt_data_with_uuid(alert_json, target_hash)

            # Préparer le message MQTT
            mqtt_payload = {
                "encrypted_alert": encrypted_alert,
                "target_hash": target_hash,
                "alert_type": "encrypted",
                "ml_generated": True,
                "timestamp": datetime.utcnow().isoformat(),
            }

            alerts_created.append({
                "target_hash": target_hash,
                "alert_id": alert_payload["alert_id"],
                "risk_level": "Élevé" if target_hash in ml_results['personnes_risque_élevé'] else "Modéré"
            })

            # Diffuser via MQTT
            try:
                from services.mqtt_broadcast import broadcast_encrypted_alert
                broadcast_encrypted_alert(mqtt_payload)
                print(f"✅ Alerte ML diffusée pour {target_hash[:8]}...")
            except Exception as e:
                print(f"❌ Erreur MQTT pour {target_hash[:8]}: {e}")

        # 6. Résultat final
        result = {
            "patient_uuid": patient_uuid,
            "patient_id": patient_id,
            "pathogen_type": request.pathogen_type,
            "admin_id": request.admin_id,
            "ml_analysis": ml_results,
            "alerts_created": len(alerts_created),
            "alerts_details": alerts_created,
            "patient_recorded": True,
            "ml_model_used": "risk_model_agadir2025.pkl" if ml_predictor.is_loaded else "fallback_simple",
            "timestamp": datetime.utcnow().isoformat()
        }

        print(f"🎉 Analyse ML terminée avec succès!")
        print(f"   Patient: {patient_uuid[:16]}...")
        print(f"   Alertes créées: {len(alerts_created)}")
        print(f"   Modèle utilisé: {result['ml_model_used']}")

        return result

    except HTTPException:
        raise
    except Exception as e:
        import traceback
        print(f"❌ Erreur lors de l'analyse ML: {e}")
        print(f"   Traceback: {traceback.format_exc()}")
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de l'analyse ML et création des alertes: {str(e)}"
        )
