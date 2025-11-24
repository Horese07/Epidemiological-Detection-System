"""
Epidemic Management API Router
Endpoints pour reporter les cas d'épidémie et gérer les alertes.
"""

from fastapi import APIRouter, HTTPException, status, Query
from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime
from services.epidemic_notifier import get_epidemic_service
import json
import os

router = APIRouter(prefix="/api/epidemic", tags=["Epidemic Management"])

# ==================== Pydantic Models ====================

class EpidemicCaseCreate(BaseModel):
    """Modèle pour créer un nouveau cas d'épidémie."""
    from_hash: str
    disease_name: str
    severity: str = "mild"  # mild, moderate, severe


class ContactDetail(BaseModel):
    """Détails du contact réel."""
    start_time: str
    end_time: str
    duration_min: float
    avg_distance_m: float
    min_distance_m: float
    max_distance_m: float
    ping_count: int
    zone_id: int


class AlertResponse(BaseModel):
    """Modèle de réponse pour une alerte."""
    alert_id: int
    to_hash: str
    disease_name: str
    severity: str
    exposure_risk: str
    alert_status: str
    contact_details: ContactDetail
    created_at: str
    notified_at: Optional[str] = None


class AlertAck(BaseModel):
    """Modèle pour reconnaître une alerte."""
    acknowledged: bool = True


class EpidemicCaseResponse(BaseModel):
    """Réponse à la création d'un cas."""
    case_id: int
    disease_name: str
    from_hash: str
    alerts_created: int
    severity: str
    created_at: str


# ==================== Routes ====================

@router.post("/case/report", response_model=EpidemicCaseResponse)
def report_epidemic_case(case: EpidemicCaseCreate):
    """
    Reporter un nouveau cas d'épidémie confirmé.
    
    Backend créera automatiquement des alertes pour tous les contacts réels.
    
    **Paramètres:**
    - `from_hash`: Hash du bracelet/personne infectée
    - `disease_name`: Nom de la maladie (ex: COVID-19, Grippe)
    - `severity`: Sévérité (mild, moderate, severe)
    
    **Exemple:**
    ```json
    {
        "from_hash": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
        "disease_name": "COVID-19",
        "severity": "moderate"
    }
    ```
    
    **Retour:**
    - `case_id`: ID unique du cas
    - `alerts_created`: Nombre d'alertes générées
    """
    service = get_epidemic_service()
    
    case_id = int(datetime.utcnow().timestamp())
    case_info = {
        'case_id': case_id,
        'from_hash': case.from_hash,
        'disease_name': case.disease_name,
        'severity': case.severity,
        'confirmed_at': datetime.utcnow().isoformat()
    }
    
    # Créer les alertes pour tous les contacts
    alerts = service.process_epidemic_case(case_info)

    if not alerts:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No real contacts (≥2 min) found for this case."
        )

    # Sauvegarder les alertes (status remains pending)
    service.save_alerts(alerts)

    # Broadcast alerts server-side. The broadcast is recorded and an immediate
    # delivery attempt is made; only devices with matching tokens will be
    # marked as having received (notified) the alert.
    from services.notification_service import NotificationService
    notif_service = NotificationService()
    notif_results = notif_service.broadcast_alerts(alerts)
    
    return {
        'case_id': case_id,
        'disease_name': case.disease_name,
        'from_hash': case.from_hash,
        'alerts_created': len(alerts),
        'severity': case.severity,
        'created_at': datetime.utcnow().isoformat()
    }


@router.get("/alerts/active")
def get_active_alerts(to_hash: Optional[str] = Query(None, description="Filter by contact hash")):
    """
    Récupérer les alertes actives.
    
    **Paramètres:**
    - `to_hash` (optionnel): Filter pour un contact spécifique
    
    **Exemple:**
    ```
    GET /api/epidemic/alerts/active
    GET /api/epidemic/alerts/active?to_hash=b45b876f...
    ```
    
    **Retour:**
    Liste des alertes avec statut, risque, et détails du contact.
    """
    alerts_file = 'active_alerts.json'
    
    if not os.path.exists(alerts_file):
        return {'alerts': [], 'total': 0}
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            all_alerts = json.load(f)
    except:
        return {'alerts': [], 'total': 0}
    
    # Filtrer par to_hash si fourni
    if to_hash:
        filtered = [a for a in all_alerts if a.get('to_hash') == to_hash and a.get('alert_status') in ['pending', 'notified']]
    else:
        filtered = [a for a in all_alerts if a.get('alert_status') in ['pending', 'notified']]
    
    return {
        'alerts': filtered,
        'total': len(filtered)
    }


@router.get("/alerts/all")
def get_all_alerts(status_filter: Optional[str] = Query(None, description="Filter by status: pending, notified, acknowledged, doctor_visited")):
    """
    Récupérer toutes les alertes (avec filtrage optionnel par statut).
    
    **Statuts possibles:**
    - `pending`: Alerte créée, en attente de notification
    - `notified`: Notification envoyée
    - `acknowledged`: Personne a reconnu l'alerte
    - `doctor_visited`: Visite médicale confirmée
    - `cleared`: Pas de symptômes, alerte levée
    
    **Exemple:**
    ```
    GET /api/epidemic/alerts/all
    GET /api/epidemic/alerts/all?status_filter=notified
    ```
    """
    alerts_file = 'active_alerts.json'
    
    if not os.path.exists(alerts_file):
        return {'alerts': [], 'total': 0, 'summary': {}}
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            all_alerts = json.load(f)
    except:
        return {'alerts': [], 'total': 0, 'summary': {}}
    
    # Filtrer par statut si fourni
    if status_filter:
        filtered = [a for a in all_alerts if a.get('alert_status') == status_filter]
    else:
        filtered = all_alerts
    
    # Calculer un résumé
    summary = {
        'total': len(filtered),
        'by_status': {},
        'by_risk_level': {},
        'by_disease': {}
    }
    
    for alert in filtered:
        # Par statut
        status = alert.get('alert_status', 'unknown')
        summary['by_status'][status] = summary['by_status'].get(status, 0) + 1
        
        # Par risque
        risk = alert.get('exposure_risk', 'unknown')
        summary['by_risk_level'][risk] = summary['by_risk_level'].get(risk, 0) + 1
        
        # Par maladie
        disease = alert.get('disease_name', 'unknown')
        summary['by_disease'][disease] = summary['by_disease'].get(disease, 0) + 1
    
    return {
        'alerts': filtered,
        'total': len(filtered),
        'summary': summary
    }


@router.post("/alerts/{alert_id}/acknowledge")
def acknowledge_alert(alert_id: int, ack: AlertAck):
    """
    Confirmer que le contact a pris connaissance de l'alerte.
    
    **Paramètres:**
    - `alert_id`: ID de l'alerte
    - `acknowledged`: true pour confirmer
    
    **Exemple:**
    ```
    POST /api/epidemic/alerts/123/acknowledge
    { "acknowledged": true }
    ```
    """
    alerts_file = 'active_alerts.json'
    
    if not os.path.exists(alerts_file):
        raise HTTPException(status_code=404, detail="Alert file not found")
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            all_alerts = json.load(f)
    except:
        raise HTTPException(status_code=500, detail="Error reading alerts")
    
    # Trouver et mettre à jour l'alerte
    for alert in all_alerts:
        if alert.get('alert_id') == alert_id:
            alert['alert_status'] = 'acknowledged'
            alert['acknowledged_at'] = datetime.utcnow().isoformat()
            
            # Sauvegarder
            with open(alerts_file, 'w', encoding='utf-8') as f:
                json.dump(all_alerts, f, indent=2, ensure_ascii=False)
            
            return {
                'success': True,
                'message': 'Alert acknowledged. Please visit a doctor within 24 hours.',
                'alert_id': alert_id,
                'new_status': 'acknowledged'
            }
    
    raise HTTPException(status_code=404, detail="Alert not found")


@router.post("/alerts/{alert_id}/doctor-visit")
def report_doctor_visit(alert_id: int):
    """
    Confirmer une visite médicale (réduction du risque).
    
    **Exemple:**
    ```
    POST /api/epidemic/alerts/123/doctor-visit
    ```
    
    **Retour:**
    Confirmation de la visite et mise à jour du statut.
    """
    alerts_file = 'active_alerts.json'
    
    if not os.path.exists(alerts_file):
        raise HTTPException(status_code=404, detail="Alert file not found")
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            all_alerts = json.load(f)
    except:
        raise HTTPException(status_code=500, detail="Error reading alerts")
    
    # Trouver et mettre à jour l'alerte
    for alert in all_alerts:
        if alert.get('alert_id') == alert_id:
            alert['alert_status'] = 'doctor_visited'
            alert['doctor_visit_date'] = datetime.utcnow().isoformat()
            alert['doctor_visited'] = True
            
            # Sauvegarder
            with open(alerts_file, 'w', encoding='utf-8') as f:
                json.dump(all_alerts, f, indent=2, ensure_ascii=False)
            
            return {
                'success': True,
                'message': 'Doctor visit confirmed. Your status has been updated.',
                'alert_id': alert_id,
                'new_status': 'doctor_visited',
                'visit_date': alert['doctor_visit_date']
            }
    
    raise HTTPException(status_code=404, detail="Alert not found")


@router.get("/case/{case_id}/contacts")
def get_contacts_for_case(case_id: int):
    """
    Récupérer tous les contacts d'un cas (pour tracking médical).
    
    **Paramètres:**
    - `case_id`: ID du cas d'épidémie
    
    **Exemple:**
    ```
    GET /api/epidemic/case/1234567890/contacts
    ```
    
    **Retour:**
    Liste complète des contacts et expositions pour ce cas.
    """
    alerts_file = 'active_alerts.json'
    
    if not os.path.exists(alerts_file):
        return {'case_id': case_id, 'contacts': [], 'total': 0}
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            all_alerts = json.load(f)
    except:
        return {'case_id': case_id, 'contacts': [], 'total': 0}
    
    filtered = [a for a in all_alerts if a.get('case_id') == case_id]
    
    return {
        'case_id': case_id,
        'disease_name': filtered[0].get('disease_name') if filtered else None,
        'contacts': filtered,
        'total': len(filtered)
    }


@router.get("/stats")
def get_epidemic_stats():
    """
    Récupérer les statistiques épidémiologiques globales.
    
    **Retour:**
    - Nombre total d'alertes par statut
    - Maladies détectées
    - Niveaux de risque
    - Taux de doctor visits
    """
    alerts_file = 'active_alerts.json'
    
    if not os.path.exists(alerts_file):
        return {
            'total_alerts': 0,
            'by_status': {},
            'by_disease': {},
            'by_risk': {},
            'doctor_visit_rate': 0.0
        }
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            all_alerts = json.load(f)
    except:
        return {
            'total_alerts': 0,
            'by_status': {},
            'by_disease': {},
            'by_risk': {},
            'doctor_visit_rate': 0.0
        }
    
    stats = {
        'total_alerts': len(all_alerts),
        'by_status': {},
        'by_disease': {},
        'by_risk': {},
        'doctor_visit_count': 0,
        'doctor_visit_rate': 0.0
    }
    
    for alert in all_alerts:
        # Par statut
        status = alert.get('alert_status', 'unknown')
        stats['by_status'][status] = stats['by_status'].get(status, 0) + 1
        
        # Par maladie
        disease = alert.get('disease_name', 'unknown')
        stats['by_disease'][disease] = stats['by_disease'].get(disease, 0) + 1
        
        # Par risque
        risk = alert.get('exposure_risk', 'unknown')
        stats['by_risk'][risk] = stats['by_risk'].get(risk, 0) + 1
        
        # Doctor visits
        if alert.get('doctor_visited'):
            stats['doctor_visit_count'] += 1
    
    # Calculer le taux
    if stats['total_alerts'] > 0:
        stats['doctor_visit_rate'] = round(
            (stats['doctor_visit_count'] / stats['total_alerts']) * 100, 2
        )
    
    return stats
