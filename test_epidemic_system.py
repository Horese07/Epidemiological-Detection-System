"""
Test et Démonstration du Système de Notification Épidémiologique

Ce script teste:
1. L'agrégation des contacts (pings bruts → contacts réels ≥2 min)
2. La création d'alertes pour une épidémie
3. Le workflow complet de notification
"""

import json
import logging
from datetime import datetime, timedelta
from services.contact_aggregator import ContactAggregator
from services.epidemic_notifier import EpidemicNotificationService

# Configuration logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

def print_section(title: str):
    """Afficher une section formatée."""
    print("\n" + "=" * 70)
    print(f"  {title}")
    print("=" * 70 + "\n")


def test_contact_aggregation():
    """Test 1: Agrégation des contacts."""
    print_section("TEST 1: AGRÉGATION DES CONTACTS (Pings → Contacts réels)")
    
    aggregator = ContactAggregator('contacts_db.json', time_gap_sec=60)
    
    print(f"✓ Pings chargés: {len(aggregator.contacts_db)}")
    print(f"✓ Contacts réels identifiés (≥2 min): {len(aggregator.real_contacts)}\n")
    
    if aggregator.real_contacts:
        print("Premiers 5 contacts réels:\n")
        for i, contact in enumerate(aggregator.real_contacts[:5], 1):
            print(f"[{i}] Contact réel #{contact['real_contact_id']}")
            print(f"    De: {contact['from_hash'][:16]}...")
            print(f"    À: {contact['to_hash'][:16]}...")
            print(f"    Durée: {contact['duration_min']:.1f} minutes")
            print(f"    Distance moyenne: {contact['avg_distance_m']:.2f}m (min: {contact['min_distance_m']:.2f}m)")
            print(f"    Pings: {contact['ping_count']}")
            print(f"    Temps: {contact['start_time']} → {contact['end_time']}")
            print()
    
    return aggregator


def test_epidemic_notification(aggregator: ContactAggregator):
    """Test 2: Notification d'épidémie et création d'alertes."""
    print_section("TEST 2: NOTIFICATION ÉPIDÉMIOLOGIQUE ET ALERTES")
    
    service = EpidemicNotificationService()
    
    # Simuler un cas d'épidémie
    if not aggregator.real_contacts:
        print("❌ Pas de contacts réels pour tester.")
        return None
    
    # Utiliser le premier contact comme personne infectée
    infected_hash = aggregator.real_contacts[0]['from_hash']
    
    case_info = {
        'case_id': int(datetime.utcnow().timestamp()),
        'from_hash': infected_hash,
        'disease_name': 'COVID-19',
        'severity': 'moderate',
        'confirmed_at': datetime.utcnow().isoformat()
    }
    
    print(f"Cas d'épidémie rapporté:")
    print(f"  Personne infectée: {infected_hash[:16]}...")
    print(f"  Maladie: {case_info['disease_name']}")
    print(f"  Sévérité: {case_info['severity']}\n")
    
    # Créer les alertes
    alerts = service.process_epidemic_case(case_info)
    
    print(f"✓ {len(alerts)} alertes créées pour les contacts exposés\n")
    
    if alerts:
        print("Premières 3 alertes:\n")
        for i, alert in enumerate(alerts[:3], 1):
            print(f"[{i}] Alerte #{alert['alert_id']}")
            print(f"    Contact exposé: {alert['to_hash'][:16]}...")
            print(f"    Risque: {alert['exposure_risk'].upper()}")
            print(f"    Durée du contact: {alert['contact_details']['duration_min']:.1f} min")
            print(f"    Distance: {alert['contact_details']['min_distance_m']:.2f}m - {alert['contact_details']['max_distance_m']:.2f}m")
            print(f"    Status: {alert['alert_status']}")
            print()
    
    return alerts


def test_notification_workflow(alerts: list):
    """Test 3: Workflow de notification et confirmation."""
    print_section("TEST 3: WORKFLOW DE NOTIFICATION")
    
    if not alerts:
        print("❌ Pas d'alertes à traiter.")
        return
    
    service = EpidemicNotificationService()
    
    print(f"Envoi de notifications pour {len(alerts)} alertes...\n")
    
    # Envoyer les notifications
    notified_alerts = [service.notify_contact(alert) for alert in alerts[:3]]
    
    # Sauvegarder
    service.save_alerts(notified_alerts)
    
    print(f"\n✓ Alertes sauvegardées dans 'active_alerts.json'")
    
    # Simuler des confirmations
    print("\n" + "-" * 70)
    print("SIMULATION: Confirmation de réception et visite médicale")
    print("-" * 70 + "\n")
    
    for i, alert in enumerate(notified_alerts[:2], 1):
        alert_id = alert['alert_id']
        
        # Reconnaître l'alerte
        ack_result = service.acknowledge_alert(alert_id)
        print(f"[{i}] Alerte #{alert_id} reconnue")
        print(f"    Personne: {alert['to_hash'][:16]}...")
        print(f"    Message: {ack_result['message']}\n")
        
        # Confirmer visite médicale
        doc_result = service.mark_doctor_visited(alert_id)
        print(f"    → Visite médicale confirmée")
        print(f"      Status: {doc_result['alert_status']}")
        print(f"      Date: {doc_result['doctor_visit_date']}\n")


def test_statistics():
    """Test 4: Statistiques et rapports."""
    print_section("TEST 4: STATISTIQUES ET RAPPORTS")
    
    alerts_file = 'active_alerts.json'
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            alerts = json.load(f)
    except FileNotFoundError:
        print(f"❌ Fichier {alerts_file} non trouvé.")
        return
    
    print(f"Total d'alertes: {len(alerts)}\n")
    
    # Par statut
    by_status = {}
    for alert in alerts:
        status = alert.get('alert_status', 'unknown')
        by_status[status] = by_status.get(status, 0) + 1
    
    print("Par statut:")
    for status, count in by_status.items():
        print(f"  • {status.upper()}: {count}")
    print()
    
    # Par risque
    by_risk = {}
    for alert in alerts:
        risk = alert.get('exposure_risk', 'unknown')
        by_risk[risk] = by_risk.get(risk, 0) + 1
    
    print("Par niveau de risque:")
    for risk, count in sorted(by_risk.items()):
        print(f"  • {risk.upper()}: {count}")
    print()
    
    # Par maladie
    by_disease = {}
    for alert in alerts:
        disease = alert.get('disease_name', 'unknown')
        by_disease[disease] = by_disease.get(disease, 0) + 1
    
    print("Par maladie:")
    for disease, count in by_disease.items():
        print(f"  • {disease}: {count}")
    print()
    
    # Taux de visite médicale
    doctor_visits = sum(1 for a in alerts if a.get('doctor_visited'))
    if alerts:
        doctor_rate = (doctor_visits / len(alerts)) * 100
        print(f"Visites médicales confirmées: {doctor_visits}/{len(alerts)} ({doctor_rate:.1f}%)")


def test_contact_exposure_tracking():
    """Test 5: Suivi des personnes exposées."""
    print_section("TEST 5: SUIVI DES PERSONNES EXPOSÉES")
    
    alerts_file = 'active_alerts.json'
    
    try:
        with open(alerts_file, 'r', encoding='utf-8') as f:
            alerts = json.load(f)
    except FileNotFoundError:
        print(f"❌ Fichier {alerts_file} non trouvé.")
        return
    
    # Grouper par personne exposée
    by_person = {}
    for alert in alerts:
        to_hash = alert.get('to_hash')
        if to_hash not in by_person:
            by_person[to_hash] = []
        by_person[to_hash].append(alert)
    
    print(f"Personnes exposées: {len(by_person)}\n")
    
    # Afficher les personnes à risque élevé
    print("Personnes à risque ÉLEVÉ:\n")
    high_risk_people = [
        (hash, alerts) for hash, alerts in by_person.items()
        if any(a.get('exposure_risk') == 'high' for a in alerts)
    ]
    
    if high_risk_people:
        for i, (person_hash, person_alerts) in enumerate(high_risk_people[:5], 1):
            high_count = sum(1 for a in person_alerts if a.get('exposure_risk') == 'high')
            doctor_visited = sum(1 for a in person_alerts if a.get('doctor_visited'))
            
            print(f"[{i}] Personne: {person_hash[:16]}...")
            print(f"    Expositions: {len(person_alerts)} (dont {high_count} à risque élevé)")
            print(f"    Visites médicales: {doctor_visited}")
            print(f"    Maladies: {', '.join(set(a.get('disease_name') for a in person_alerts))}")
            print()
    else:
        print("Aucune personne à risque élevé.")


def main():
    """Exécution principale des tests."""
    print("\n")
    print("╔" + "=" * 68 + "╗")
    print("║" + " " * 68 + "║")
    print("║" + "  SYSTÈME DE NOTIFICATION ÉPIDÉMIOLOGIQUE - TEST COMPLET".center(68) + "║")
    print("║" + " " * 68 + "║")
    print("╚" + "=" * 68 + "╝")
    
    try:
        # Test 1: Agrégation
        aggregator = test_contact_aggregation()
        
        # Test 2: Notification
        alerts = test_epidemic_notification(aggregator)
        
        # Test 3: Workflow
        if alerts:
            test_notification_workflow(alerts)
        
        # Test 4: Statistiques
        test_statistics()
        
        # Test 5: Suivi
        test_contact_exposure_tracking()
        
        # Résumé
        print_section("✅ RÉSUMÉ DE L'EXÉCUTION")
        print("Tous les tests ont été exécutés avec succès!")
        print("\nFichiers générés:")
        print("  • contacts_db.json - Base de données des contacts")
        print("  • real_contacts.json - Contacts réels agrégés")
        print("  • active_alerts.json - Alertes épidémiologiques actives")
        print("\nEndpoints API disponibles:")
        print("  POST   /api/epidemic/case/report - Reporter un cas")
        print("  GET    /api/epidemic/alerts/active - Voir les alertes")
        print("  GET    /api/epidemic/alerts/all - Toutes les alertes")
        print("  GET    /api/epidemic/stats - Statistiques")
        print("  POST   /api/epidemic/alerts/{id}/acknowledge - Reconnaître")
        print("  POST   /api/epidemic/alerts/{id}/doctor-visit - Visite médicale")
        
    except Exception as e:
        print(f"\n❌ ERREUR: {str(e)}")
        import traceback
        traceback.print_exc()


if __name__ == '__main__':
    main()
