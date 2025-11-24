"""
Simplified Alert System Test
Tests core alert workflow without dependencies
"""

import json
import requests
import time
from datetime import datetime

BASE_URL = "http://127.0.0.1:8000"

def log(status, msg, detail=None):
    ts = datetime.now().strftime("%H:%M:%S")
    print(f"\n[{ts}] {status:15} | {msg}")
    if detail:
        print(f"                 └─ {detail}")

def test_alert_system():
    print("\n" + "="*70)
    print("  🚨 ALERT SYSTEM - SIMPLIFIED TEST")
    print("="*70)
    
    # TEST 1: Load data
    print("\n[TEST 1] Load Contacts")
    try:
        with open('contacts_db.json', 'r') as f:
            contacts = json.load(f)
        log("✅ PASS", f"Loaded contacts", f"{len(contacts)} contacts found")
    except Exception as e:
        log("❌ FAIL", "Load contacts", str(e))
        return
    
    # TEST 2: Check API is running
    print("\n[TEST 2] Check API Health")
    try:
        response = requests.get(f"{BASE_URL}/", timeout=2)
        if response.status_code == 200:
            log("✅ PASS", "API is running", response.json().get('message'))
        else:
            log("❌ FAIL", f"API returned {response.status_code}")
            return
    except requests.ConnectionError as e:
        log("❌ FAIL", "Cannot connect to API", "Make sure server is running on port 8000")
        return
    
    # TEST 3: Report case (without QR token)
    print("\n[TEST 3] Report Epidemic Case")
    try:
        from_hash = contacts[0]['from_hash']
        
        case_data = {
            "from_hash": from_hash,
            "disease_name": "COVID-19",
            "severity": "moderate"
        }
        
        response = requests.post(
            f"{BASE_URL}/api/epidemic/case/report",
            json=case_data
        )
        
        if response.status_code == 200:
            case = response.json()
            log("✅ PASS", "Case reported", {
                "case_id": case.get('case_id'),
                "alerts_created": case.get('alerts_created'),
                "disease": case.get('disease_name')
            })
            case_id = case.get('case_id')
        else:
            log("❌ FAIL", f"Case report failed: {response.status_code}", response.text)
            return
    except Exception as e:
        log("❌ FAIL", "Report case error", str(e))
        return
    
    # TEST 4: Get active alerts
    print("\n[TEST 4] Retrieve Active Alerts")
    try:
        response = requests.get(f"{BASE_URL}/api/epidemic/alerts/active")
        
        if response.status_code == 200:
            data = response.json()
            alerts = data.get('alerts', [])
            log("✅ PASS", f"Got active alerts", f"{len(alerts)} alert(s)")
            
            if alerts:
                alert = alerts[0]
                log("ℹ️  INFO", "First alert details", {
                    "alert_id": alert.get('alert_id'),
                    "disease": alert.get('disease_name'),
                    "risk": alert.get('exposure_risk'),
                    "status": alert.get('alert_status'),
                    "duration": f"{alert.get('contact_details', {}).get('duration_min')} min",
                    "distance": f"{alert.get('contact_details', {}).get('min_distance_m')} m"
                })
                alert_id = alert.get('alert_id')
            else:
                log("⚠️  WARN", "No alerts created", "Check contact aggregation")
                alert_id = None
        else:
            log("❌ FAIL", f"Get alerts failed: {response.status_code}")
            return
    except Exception as e:
        log("❌ FAIL", "Get alerts error", str(e))
        return
    
    # TEST 5: Acknowledge alert
    if alert_id:
        print("\n[TEST 5] Acknowledge Alert")
        try:
            response = requests.post(
                f"{BASE_URL}/api/epidemic/alerts/{alert_id}/acknowledge",
                json={"acknowledged": True}
            )
            
            if response.status_code == 200:
                result = response.json()
                log("✅ PASS", "Alert acknowledged", {
                    "new_status": result.get('new_status'),
                    "acknowledged_at": result.get('acknowledged_at')
                })
            else:
                log("❌ FAIL", f"Acknowledge failed: {response.status_code}", response.text)
        except Exception as e:
            log("❌ FAIL", "Acknowledge error", str(e))
    
    # TEST 6: Doctor visit
    if alert_id:
        print("\n[TEST 6] Doctor Visit Confirmation")
        try:
            response = requests.post(
                f"{BASE_URL}/api/epidemic/alerts/{alert_id}/doctor-visit"
            )
            
            if response.status_code == 200:
                result = response.json()
                log("✅ PASS", "Doctor visit recorded", {
                    "new_status": result.get('new_status'),
                    "visit_date": result.get('doctor_visit_date')
                })
            else:
                log("❌ FAIL", f"Doctor visit failed: {response.status_code}", response.text)
        except Exception as e:
            log("❌ FAIL", "Doctor visit error", str(e))
    
    # TEST 7: Get statistics
    print("\n[TEST 7] Epidemic Statistics")
    try:
        response = requests.get(f"{BASE_URL}/api/epidemic/stats")
        
        if response.status_code == 200:
            stats = response.json()
            log("✅ PASS", "Got statistics", {
                "total_alerts": stats.get('total_alerts'),
                "by_status": stats.get('by_status'),
                "by_risk": stats.get('by_risk_level'),
                "doctor_visit_rate": f"{stats.get('doctor_visit_rate', 0):.1f}%"
            })
        else:
            log("❌ FAIL", f"Get stats failed: {response.status_code}")
    except Exception as e:
        log("❌ FAIL", "Get stats error", str(e))
    
    # TEST 8: Case contacts
    if case_id:
        print("\n[TEST 8] Case Contacts Lookup")
        try:
            response = requests.get(f"{BASE_URL}/api/epidemic/case/{case_id}/contacts")
            
            if response.status_code == 200:
                data = response.json()
                contacts_list = data.get('contacts', [])
                log("✅ PASS", "Got case contacts", {
                    "total_exposed": len(contacts_list),
                    "disease": data.get('disease_name')
                })
            else:
                log("❌ FAIL", f"Get contacts failed: {response.status_code}")
        except Exception as e:
            log("❌ FAIL", "Get contacts error", str(e))
    
    print("\n" + "="*70)
    print("  ✅ ALERT SYSTEM TEST COMPLETED")
    print("="*70 + "\n")

if __name__ == "__main__":
    test_alert_system()
