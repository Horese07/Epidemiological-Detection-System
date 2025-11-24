"""
Complete Alert System Test Suite
End-to-end testing of epidemic alert workflow with comprehensive validation
"""

import json
import time
import sys
from datetime import datetime
from pathlib import Path
from typing import Dict, List

# ============================================================================
# TEST DATA SETUP
# ============================================================================

ZONES = [
    {"zone_id": 1, "name": "Hall Principal", "mac": "48:e7:29:97:de:f0"},
    {"zone_id": 2, "name": "Zone Quarantaine", "mac": "48:e7:29:97:de:f1"},
    {"zone_id": 3, "name": "Infirmerie", "mac": "48:e7:29:97:de:f2"},
    {"zone_id": 4, "name": "Salle d'Attente", "mac": "48:e7:29:97:de:f3"},
    {"zone_id": 5, "name": "Entrée", "mac": "48:e7:29:97:de:f4"},
]

# Load real alerts
try:
    with open('active_alerts.json', 'r') as f:
        ACTIVE_ALERTS = json.load(f)
except FileNotFoundError:
    ACTIVE_ALERTS = []

class AlertSystemTester:
    def __init__(self):
        self.access_token = None
        self.test_results = []
        self.case_id = None
        self.alerts = []
    
    def log(self, status: str, message: str, details: Dict = None):
        """Log test results"""
        timestamp = datetime.now().strftime("%H:%M:%S")
        print(f"\n[{timestamp}] {status:15} | {message}")
        if details:
            print(f"                 └─ {details}")
        
        self.test_results.append({
            "timestamp": timestamp,
            "status": status,
            "message": message,
            "details": details
        })
    
    def print_header(self, title: str):
        """Print section header"""
        print(f"\n{'='*70}")
        print(f"  {title}")
        print(f"{'='*70}")
    
    # ==================== TEST 1: Load Test Data ====================
    def test_load_data(self):
        """Test 1: Load contacts from JSON"""
        self.print_header("TEST 1: Load Test Data")
        
        try:
            with open('contacts_db.json', 'r') as f:
                contacts = json.load(f)
            
            if isinstance(contacts, dict):
                contact_count = len(contacts.get('contacts', contacts))
            else:
                contact_count = len(contacts)
            
            self.log("✅ PASS", f"Loaded {contact_count} contacts from contacts_db.json")
            
            # Show sample contact
            if isinstance(contacts, dict):
                sample = list(contacts.items())[0] if isinstance(contacts, dict) else contacts[0]
            else:
                sample = contacts[0]
            
            self.log("ℹ️  INFO", "Sample contact data", sample)
            return True
        
        except Exception as e:
            self.log("❌ FAIL", f"Failed to load contacts: {str(e)}")
            return False
    
    # ==================== TEST 2: Scan QR (Authentication) ====================
    def test_qr_scan(self):
        """Test 2: Simulate QR scan and get auth token"""
        self.print_header("TEST 2: QR Scan & Authentication")
        
        try:
            # Load encrypted QR payload
            with open('qr_codes_data.json', 'r') as f:
                qr_data = json.load(f)
            
            # Take first contact as test subject
            if isinstance(qr_data, list) and len(qr_data) > 0:
                qr_payload = qr_data[0]['encrypted_payload']
            else:
                self.log("❌ FAIL", "No QR data found")
                return False
            
            # Simulate QR scan
            response = requests.get(
                API_ROUTES["scan"],
                params={"qr": qr_payload}
            )
            
            if response.status_code == 200:
                data = response.json()
                self.access_token = data.get('access_token')
                
                self.log("✅ PASS", "QR scan successful")
                self.log("ℹ️  INFO", "Token received", {
                    "access_token": self.access_token[:20] + "...",
                    "token_type": data.get('token_type'),
                    "expires_in": data.get('expires_in')
                })
                return True
            else:
                self.log("❌ FAIL", f"QR scan failed: {response.status_code}", response.json())
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"QR scan error: {str(e)}")
            return False
    
    # ==================== TEST 3: Report Case ====================
    def test_report_case(self):
        """Test 3: Report confirmed epidemic case"""
        self.print_header("TEST 3: Report Confirmed Case")
        
        try:
            # Load contacts to get a valid from_hash
            with open('contacts_db.json', 'r') as f:
                contacts = json.load(f)
            
            if isinstance(contacts, dict):
                contacts_list = contacts.get('contacts', list(contacts.values()))
            else:
                contacts_list = contacts
            
            if not contacts_list:
                self.log("❌ FAIL", "No contacts to test")
                return False
            
            # Use first contact as the infected person
            from_hash = contacts_list[0].get('from_hash')
            
            case_data = {
                "from_hash": from_hash,
                "disease_name": "COVID-19",
                "severity": "moderate"
            }
            
            response = requests.post(
                API_ROUTES["case_report"],
                json=case_data,
                headers={"Authorization": f"Bearer {self.access_token}"} if self.access_token else {}
            )
            
            if response.status_code == 200:
                result = response.json()
                self.case_id = result.get('case_id')
                
                self.log("✅ PASS", "Case reported successfully")
                self.log("ℹ️  INFO", "Case details", {
                    "case_id": self.case_id,
                    "disease": result.get('disease_name'),
                    "severity": result.get('severity'),
                    "alerts_created": result.get('alerts_created')
                })
                return True
            else:
                self.log("❌ FAIL", f"Case report failed: {response.status_code}", response.json())
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"Case report error: {str(e)}")
            return False
    
    # ==================== TEST 4: Check Active Alerts ====================
    def test_active_alerts(self):
        """Test 4: Retrieve active alerts"""
        self.print_header("TEST 4: Check Active Alerts")
        
        try:
            response = requests.get(
                API_ROUTES["alerts_active"],
                headers={"Authorization": f"Bearer {self.access_token}"} if self.access_token else {}
            )
            
            if response.status_code == 200:
                data = response.json()
                alerts = data.get('alerts', [])
                
                if alerts:
                    self.alerts = alerts
                    self.log("✅ PASS", f"Retrieved {len(alerts)} active alert(s)")
                    
                    for idx, alert in enumerate(alerts, 1):
                        self.log("ℹ️  INFO", f"Alert #{idx}", {
                            "alert_id": alert.get('alert_id'),
                            "disease": alert.get('disease_name'),
                            "risk_level": alert.get('exposure_risk'),
                            "status": alert.get('alert_status'),
                            "duration": alert.get('contact_details', {}).get('duration_min'),
                            "distance": alert.get('contact_details', {}).get('min_distance_m')
                        })
                    return True
                else:
                    self.log("⚠️  WARN", "No active alerts found")
                    return True
            else:
                self.log("❌ FAIL", f"Get alerts failed: {response.status_code}")
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"Get alerts error: {str(e)}")
            return False
    
    # ==================== TEST 5: Acknowledge Alert ====================
    def test_acknowledge_alert(self):
        """Test 5: Contact acknowledges alert"""
        self.print_header("TEST 5: Contact Acknowledges Alert")
        
        if not self.alerts:
            self.log("⚠️  SKIP", "No alerts to acknowledge")
            return True
        
        try:
            alert = self.alerts[0]
            alert_id = alert.get('alert_id')
            
            response = requests.post(
                f"{API_ROUTES['acknowledge']}/{alert_id}/acknowledge",
                json={"acknowledged": True},
                headers={"Authorization": f"Bearer {self.access_token}"} if self.access_token else {}
            )
            
            if response.status_code == 200:
                result = response.json()
                self.log("✅ PASS", f"Alert #{alert_id} acknowledged")
                self.log("ℹ️  INFO", "New status", {
                    "status": result.get('new_status'),
                    "acknowledged_at": result.get('acknowledged_at')
                })
                return True
            else:
                self.log("❌ FAIL", f"Acknowledge failed: {response.status_code}", response.json())
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"Acknowledge error: {str(e)}")
            return False
    
    # ==================== TEST 6: Doctor Visit ====================
    def test_doctor_visit(self):
        """Test 6: Contact confirms medical consultation"""
        self.print_header("TEST 6: Doctor Visit Confirmation")
        
        if not self.alerts:
            self.log("⚠️  SKIP", "No alerts for doctor visit")
            return True
        
        try:
            alert = self.alerts[0]
            alert_id = alert.get('alert_id')
            
            response = requests.post(
                f"{API_ROUTES['doctor_visit']}/{alert_id}/doctor-visit",
                headers={"Authorization": f"Bearer {self.access_token}"} if self.access_token else {}
            )
            
            if response.status_code == 200:
                result = response.json()
                self.log("✅ PASS", f"Doctor visit recorded for alert #{alert_id}")
                self.log("ℹ️  INFO", "Status update", {
                    "status": result.get('new_status'),
                    "visit_date": result.get('doctor_visit_date')
                })
                return True
            else:
                self.log("❌ FAIL", f"Doctor visit failed: {response.status_code}", response.json())
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"Doctor visit error: {str(e)}")
            return False
    
    # ==================== TEST 7: Get Statistics ====================
    def test_statistics(self):
        """Test 7: Retrieve epidemic statistics"""
        self.print_header("TEST 7: Epidemic Statistics")
        
        try:
            response = requests.get(
                API_ROUTES["stats"],
                headers={"Authorization": f"Bearer {self.access_token}"} if self.access_token else {}
            )
            
            if response.status_code == 200:
                stats = response.json()
                self.log("✅ PASS", "Retrieved epidemic statistics")
                self.log("ℹ️  INFO", "Statistics summary", {
                    "total_alerts": stats.get('total_alerts'),
                    "by_status": stats.get('by_status'),
                    "by_risk_level": stats.get('by_risk_level'),
                    "by_disease": stats.get('by_disease'),
                    "doctor_visit_rate": f"{stats.get('doctor_visit_rate', 0):.1f}%"
                })
                return True
            else:
                self.log("❌ FAIL", f"Get stats failed: {response.status_code}")
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"Get stats error: {str(e)}")
            return False
    
    # ==================== TEST 8: Case Contacts ====================
    def test_case_contacts(self):
        """Test 8: Get all contacts for a case"""
        self.print_header("TEST 8: Case Contacts Lookup")
        
        if not self.case_id:
            self.log("⚠️  SKIP", "No case_id from previous test")
            return True
        
        try:
            response = requests.get(
                f"{API_ROUTES['case_contacts']}/{self.case_id}/contacts",
                headers={"Authorization": f"Bearer {self.access_token}"} if self.access_token else {}
            )
            
            if response.status_code == 200:
                data = response.json()
                contacts = data.get('contacts', [])
                
                self.log("✅ PASS", f"Retrieved contacts for case {self.case_id}")
                self.log("ℹ️  INFO", "Case contacts summary", {
                    "total_contacts": len(contacts),
                    "disease": data.get('disease_name'),
                    "contacts_detail": f"{len(contacts)} exposed people identified"
                })
                return True
            else:
                self.log("❌ FAIL", f"Get case contacts failed: {response.status_code}")
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"Get case contacts error: {str(e)}")
            return False
    
    # ==================== TEST 9: All Alerts ====================
    def test_all_alerts(self):
        """Test 9: Retrieve all alerts (with filtering)"""
        self.print_header("TEST 9: All Alerts History")
        
        try:
            response = requests.get(
                API_ROUTES["alerts_all"],
                headers={"Authorization": f"Bearer {self.access_token}"} if self.access_token else {}
            )
            
            if response.status_code == 200:
                data = response.json()
                alerts = data.get('alerts', [])
                summary = data.get('summary', {})
                
                self.log("✅ PASS", f"Retrieved all alerts history")
                self.log("ℹ️  INFO", "Alerts breakdown", {
                    "total": summary.get('total'),
                    "by_status": summary.get('by_status'),
                    "by_risk_level": summary.get('by_risk_level'),
                    "by_disease": summary.get('by_disease')
                })
                return True
            else:
                self.log("❌ FAIL", f"Get all alerts failed: {response.status_code}")
                return False
        
        except Exception as e:
            self.log("❌ FAIL", f"Get all alerts error: {str(e)}")
            return False
    
    # ==================== Run All Tests ====================
    def run_all_tests(self):
        """Execute complete test suite"""
        self.print_header("🚨 ALERT SYSTEM COMPLETE TEST SUITE")
        
        tests = [
            ("Load Data", self.test_load_data),
            ("QR Scan", self.test_qr_scan),
            ("Report Case", self.test_report_case),
            ("Active Alerts", self.test_active_alerts),
            ("Acknowledge Alert", self.test_acknowledge_alert),
            ("Doctor Visit", self.test_doctor_visit),
            ("Statistics", self.test_statistics),
            ("Case Contacts", self.test_case_contacts),
            ("All Alerts", self.test_all_alerts)
        ]
        
        results = {}
        for test_name, test_func in tests:
            try:
                result = test_func()
                results[test_name] = "✅ PASS" if result else "❌ FAIL"
            except Exception as e:
                self.log("❌ FAIL", f"{test_name} crashed: {str(e)}")
                results[test_name] = "❌ FAIL"
        
        # Print summary
        self.print_header("📊 TEST SUMMARY")
        passed = sum(1 for v in results.values() if "PASS" in v)
        failed = sum(1 for v in results.values() if "FAIL" in v)
        
        for test_name, result in results.items():
            symbol = "✅" if "PASS" in result else "❌"
            print(f"{symbol} {test_name:25} | {result}")
        
        print(f"\n{'='*70}")
        print(f"  Total: {passed} passed, {failed} failed out of {len(tests)}")
        print(f"  Success Rate: {(passed/len(tests)*100):.1f}%")
        print(f"{'='*70}\n")
        
        return results


if __name__ == "__main__":
    print("\n🔍 Starting Alert System Test Suite...\n")
    
    tester = AlertSystemTester()
    results = tester.run_all_tests()
    
    # Export results
    with open('test_alert_results.json', 'w') as f:
        json.dump({
            "timestamp": datetime.now().isoformat(),
            "test_results": tester.test_results,
            "summary": results
        }, f, indent=2)
    
    print("✅ Test results saved to test_alert_results.json\n")
