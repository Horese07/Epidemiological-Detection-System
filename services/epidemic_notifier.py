"""
Epidemic Notification Service
Service pour détecter les expositions épidémiologiques et générer des alertes.
"""

import json
import os
from datetime import datetime, timedelta
from typing import List, Dict
import logging

from services.contact_aggregator import get_contact_aggregator

logger = logging.getLogger(__name__)

class EpidemicNotificationService:
    """Service pour détecter les contacts exposés et générer des alertes."""
    
    def __init__(self, contacts_db_path: str = 'contacts_db.json', alerts_file: str = 'active_alerts.json'):
        self.contacts_db_path = contacts_db_path
        self.alerts_file = alerts_file
        self.aggregator = get_contact_aggregator()
    
    def find_contacts_by_from_hash(self, from_hash: str) -> List[Dict]:
        """
        Trouver tous les contacts réels (≥2 min) d'une personne infectée.
        Utilise le ContactAggregator au lieu de la BDD brute.
        """
        real_contacts = self.aggregator.get_real_contacts_for_hash(from_hash)
        
        if not real_contacts:
            logger.warning(f"No real contacts (≥2 min) found for {from_hash[:8]}...")
            return []
        
        logger.info(f"Found {len(real_contacts)} real contacts for {from_hash[:8]}...")
        return real_contacts
    
    def calculate_exposure_risk(self, distance: float, duration_min: int, min_distance: float = None) -> str:
        """
        Calculer le niveau de risque basé sur:
        - distance moyenne / minimale pendant le contact
        - durée du contact
        - proximité prolongée
        
        Returns: 'low', 'medium', 'high'
        """
        # Utiliser distance min si disponible (plus précis)
        check_distance = min_distance if min_distance else distance
        
        if check_distance > 2.0 or duration_min < 2:
            return 'low'
        elif check_distance > 1.5 and duration_min < 10:
            return 'low'
        elif check_distance > 1.0:
            return 'medium'
        elif duration_min < 5:
            return 'medium'
        else:  # Très proche (≤1m) ET prolongé (≥5 min)
            return 'high'
    
    def create_alert(self, case_id: int, case_info: Dict, contact: Dict) -> Dict:
        """Créer alerte à partir d'un contact réel (avec durée)."""
        avg_distance = contact.get('avg_distance_m', 2.0)
        min_distance = contact.get('min_distance_m', 2.0)
        duration_min = contact.get('duration_min', 2.0)
        
        exposure_risk = self.calculate_exposure_risk(avg_distance, duration_min, min_distance)
        
        alert = {
            'alert_id': int(datetime.utcnow().timestamp() * 1000) + case_id,
            'case_id': case_id,
            'to_hash': contact.get('to_hash'),
            'real_contact_id': contact.get('real_contact_id'),
            'from_hash': contact.get('from_hash'),
            'disease_name': case_info.get('disease_name', 'Unknown Disease'),
            'severity': case_info.get('severity', 'mild'),
            'exposure_risk': exposure_risk,
            'contact_details': {
                'start_time': contact.get('start_time'),
                'end_time': contact.get('end_time'),
                'duration_min': duration_min,
                'avg_distance_m': avg_distance,
                'min_distance_m': min_distance,
                'max_distance_m': contact.get('max_distance_m'),
                'ping_count': contact.get('ping_count'),
                'zone_id': contact.get('zone_id'),
            },
            'alert_status': 'pending',
            'created_at': datetime.utcnow().isoformat(),
            'notified_at': None,
            'acknowledged_at': None,
            'doctor_visited': False,
            'doctor_visit_date': None,
        }
        return alert
    
    def process_epidemic_case(self, case_info: Dict) -> List[Dict]:
        """
        Traiter un nouveau cas confirmé d'épidémie.
        
        Args:
            case_info: {
                'case_id': 1,
                'from_hash': '60f3352d...',
                'disease_name': 'COVID-19',
                'severity': 'moderate',
                'confirmed_at': '2025-11-21T...'
            }
        
        Returns:
            Liste des alertes créées pour les contacts exposés.
        """
        case_id = case_info.get('case_id')
        from_hash = case_info.get('from_hash')
        
        logger.info(f"Processing epidemic case {case_id} (from_hash: {from_hash})")
        
        # Trouver tous les contacts réels
        contacts = self.find_contacts_by_from_hash(from_hash)
        
        if not contacts:
            logger.warning(f"No contacts found for case {case_id}")
            return []
        
        # Créer une alerte par contact
        alerts = [self.create_alert(case_id, case_info, c) for c in contacts]
        
        logger.info(f"Created {len(alerts)} alerts for case {case_id}")
        return alerts
    
    def notify_contact(self, alert: Dict) -> Dict:
        """
        Envoyer une notification au contact exposé.
        (Placeholder pour intégration SMS/Email/Push)
        """
        to_hash = alert.get('to_hash')
        disease_name = alert.get('disease_name')
        risk_level = alert.get('exposure_risk')
        duration_min = alert.get('contact_details', {}).get('duration_min', 0)
        
        notification_message = (
            f"⚠️ ALERTE ÉPIDÉMIOLOGIQUE\n"
            f"Maladie détectée: {disease_name}\n"
            f"Niveau de risque: {risk_level.upper()}\n"
            f"Durée du contact: {duration_min:.1f} minutes\n"
            f"Vous avez eu un contact proche avec une personne infectée.\n"
            f"Veuillez consulter un médecin dans les 24h et auto-isoler-vous.\n"
            f"Bracelet ID: {to_hash[:8]}..."
        )
        
        # NOTE: actual delivery is handled by NotificationService which will
        # broadcast and verify tokens. This method only composes the message
        # and logs it for auditing; it does NOT change alert status.
        logger.info(f"NOTIFICATION (prepared) for {to_hash[:8]}...\n{notification_message}")

        # Keep the alert unchanged here; NotificationService will mark it
        # as 'notified' when a recipient device with the correct token
        # is found and the delivery simulation occurs.
        return alert
    
    def acknowledge_alert(self, alert_id: int) -> Dict:
        """Le contact reconnaît avoir reçu l'alerte."""
        return {
            'alert_id': alert_id,
            'alert_status': 'acknowledged',
            'acknowledged_at': datetime.utcnow().isoformat(),
            'message': 'Alert acknowledged. Please visit a doctor.'
        }
    
    def mark_doctor_visited(self, alert_id: int) -> Dict:
        """Marquer qu'une personne a visité le médecin."""
        return {
            'alert_id': alert_id,
            'alert_status': 'doctor_visited',
            'doctor_visit_date': datetime.utcnow().isoformat(),
            'message': 'Doctor visit confirmed. Status updated.'
        }
    
    def save_alerts(self, alerts: List[Dict], filename: str = None) -> None:
        """Sauvegarder les alertes en JSON."""
        if filename is None:
            filename = self.alerts_file
        
        # Charger les alertes existantes
        existing = []
        if os.path.exists(filename):
            try:
                with open(filename, 'r', encoding='utf-8') as f:
                    existing = json.load(f)
            except:
                existing = []
        
        # Fusionner avec les nouvelles alertes
        all_alerts = existing + alerts
        
        with open(filename, 'w', encoding='utf-8') as f:
            json.dump(all_alerts, f, indent=2, ensure_ascii=False)
        
        logger.info(f"Saved {len(alerts)} alerts to {filename}")

# Singleton instance
_epidemic_service = None

def get_epidemic_service():
    """Obtenir l'instance singleton du service d'épidémie."""
    global _epidemic_service
    if _epidemic_service is None:
        _epidemic_service = EpidemicNotificationService()
    return _epidemic_service
