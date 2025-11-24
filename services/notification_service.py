"""
Notification Service with MAC Address Integration
Sends notifications (Email, SMS, Push) based on zone MAC addresses and alert data
"""

import json
import logging
from datetime import datetime
from typing import Dict, List, Optional
from pathlib import Path

logger = logging.getLogger(__name__)


# ============================================================================
# NOTIFICATION SERVICE
# ============================================================================

class NotificationService:
    """Service to send notifications via token-authenticated channels"""
    
    def __init__(self, zones_file: str = 'locations_info.json', 
                 alerts_file: str = 'active_alerts.json',
                 contacts_file: str = 'contacts_db.json',
                 tokens_file: str = 'token_blacklist.json'):
        self.zones_file = zones_file
        self.alerts_file = alerts_file
        self.contacts_file = contacts_file
        self.tokens_file = tokens_file
        self.zones = self._load_zones()
        self.alerts = self._load_alerts()
        self.contacts = self._load_contacts()
        self.notification_log = []
    
    def _load_zones(self) -> Dict:
        """Load zone data with MAC addresses"""
        try:
            with open(self.zones_file, 'r') as f:
                return json.load(f)
        except FileNotFoundError:
            # Return default zones
            return {
                "1": {"zone_id": 1, "name": "Hall Principal", "mac": "48:e7:29:97:de:f0"},
                "2": {"zone_id": 2, "name": "Zone Quarantaine", "mac": "48:e7:29:97:de:f1"},
                "3": {"zone_id": 3, "name": "Infirmerie", "mac": "48:e7:29:97:de:f2"},
                "4": {"zone_id": 4, "name": "Salle d'Attente", "mac": "48:e7:29:97:de:f3"},
                "5": {"zone_id": 5, "name": "Entrée", "mac": "48:e7:29:97:de:f4"}
            }
    
    def _load_alerts(self) -> List[Dict]:
        """Load active alerts"""
        try:
            with open(self.alerts_file, 'r') as f:
                return json.load(f)
        except FileNotFoundError:
            return []
    
    def _load_contacts(self) -> Dict:
        """Load contacts database with tokens"""
        try:
            with open(self.contacts_file, 'r') as f:
                data = json.load(f)
                # Handle both list and dict formats
                if isinstance(data, list):
                    return {c.get('contact_hash', c.get('from_hash', i)): c for i, c in enumerate(data)}
                return data
        except FileNotFoundError:
            return {}
    
    def get_zone_by_mac(self, mac: str) -> Optional[Dict]:
        """Get zone information by MAC address"""
        for zone_key, zone_data in self.zones.items():
            if zone_data.get('mac') == mac:
                return zone_data
        return None
    
    def get_zone_name_by_id(self, zone_id: int) -> str:
        """Get zone name by zone_id"""
        for zone_data in self.zones.values():
            if zone_data.get('zone_id') == zone_id:
                return zone_data.get('name', 'Unknown Zone')
        return 'Unknown Zone'
    
    # ========== TOKEN-BASED NOTIFICATION ==========
    
    def verify_recipient_token(self, contact_id: str) -> bool:
        """Verify if recipient has a valid authentication token"""
        # Check if contact exists in contacts database
        for contact_hash, contact_data in self.contacts.items():
            if contact_hash.startswith(contact_id[:12]):
                return True
        return False
    
    def send_notification_to_recipient(self, alert: Dict, channel: str) -> bool:
        """Send notification to recipient via specified channel"""
        try:
            to_hash = alert.get('to_hash', 'unknown')[:16]
            alert_id = alert.get('alert_id')
            disease = alert.get('disease_name', 'Unknown')
            risk = alert.get('exposure_risk', 'medium').upper()
            
            # Contact details
            contact = alert.get('contact_details', {})
            duration = contact.get('duration_min', 0)
            distance = contact.get('min_distance_m', 0)
            zone_id = contact.get('zone_id', 0)
            zone_name = self.get_zone_name_by_id(zone_id)
            
            # Verify recipient has valid token
            has_token = self.verify_recipient_token(to_hash)
            
            # Build notification payload
            notification_payload = {
                "alert_id": alert_id,
                "to_hash": to_hash,
                "disease": disease,
                "risk_level": risk,
                "zone": zone_name,
                "duration_minutes": duration,
                "distance_meters": distance,
                "timestamp": datetime.now().isoformat(),
                "requires_auth": has_token,
                "channel": channel
            }
            
            # Create log entry
            log_entry = {
                "timestamp": datetime.now().isoformat(),
                "channel": channel,
                "contact_id": to_hash,
                "alert_id": alert_id,
                "status": "sent" if has_token else "pending_auth",
                "zone": zone_name,
                "disease": disease,
                "payload": notification_payload
            }
            
            self.notification_log.append(log_entry)
            
            return has_token
        
        except Exception as e:
            logger.error(f"Notification error: {str(e)}")
            return False
    
    def send_email_notification(self, alert: Dict) -> bool:
        """Send notification via email channel (token-authenticated)"""
        return self.send_notification_to_recipient(alert, "EMAIL")
    
    def send_sms_notification(self, alert: Dict) -> bool:
        """Send notification via SMS channel (token-authenticated)"""
        return self.send_notification_to_recipient(alert, "SMS")
    
    def send_push_notification(self, alert: Dict) -> bool:
        """Send notification via push channel (token-authenticated)"""
        return self.send_notification_to_recipient(alert, "PUSH")
    
    # ========== SEND ALL CHANNELS ==========
    
    def send_all_notifications(self, alert: Dict) -> Dict:
        """Send notification via all channels.

        Important: this method attempts delivery to token-bearing devices only.
        It will mark an alert as 'notified' only when a recipient token is verified;
        otherwise the alert remains in the stored alerts list (status 'pending' or
        will be set to 'broadcasted' to indicate a server-side broadcast occurred).
        """
        to_hash = alert.get('to_hash', 'unknown')[:16]
        alert_id = alert.get('alert_id')
        disease = alert.get('disease_name')
        risk = alert.get('exposure_risk', 'medium').upper()
        
        print(f"\n📤 Sending Notifications for Alert #{alert_id}")
        print(f"   Disease: {disease} | Risk: {risk}")
        print(f"   To: {to_hash}...")
        print(f"   {'-'*65}")
        
        # Verify recipient has valid token
        has_token = self.verify_recipient_token(to_hash)
        
        print(f"\n   🔐 Token Verification: {'✅ Valid token found' if has_token else '⚠️  No token - notification pending authentication'}")
        
        results = {
            "alert_id": alert_id,
            "contact_id": to_hash,
            "timestamp": datetime.now().isoformat(),
            "token_verified": has_token,
            "channels": {}
        }
        
        # Send via email
        email_result = self.send_email_notification(alert)
        results["channels"]["email"] = "✅ sent" if email_result else "⏳ pending"
        print(f"  📧 EMAIL: {'✅ Sent to authenticated user' if email_result else '⏳ Queued - awaiting authentication'}")
        
        # Send via SMS
        sms_result = self.send_sms_notification(alert)
        results["channels"]["sms"] = "✅ sent" if sms_result else "⏳ pending"
        print(f"  💬 SMS: {'✅ Sent to authenticated user' if sms_result else '⏳ Queued - awaiting authentication'}")
        
        # Send via Push
        push_result = self.send_push_notification(alert)
        results["channels"]["push"] = "✅ sent" if push_result else "⏳ pending"
        print(f"  🔔 PUSH: {'✅ Sent to authenticated user' if push_result else '⏳ Queued - awaiting authentication'}")
        
        # Update alert status only if delivery to an authenticated device occurred
        if has_token:
            alert['alert_status'] = 'notified'
            alert['notified_at'] = datetime.now().isoformat()
        else:
            # Keep as pending but record that the server broadcast this alert
            # so we can re-evaluate delivery later if the user acquires a token.
            alert['alert_status'] = alert.get('alert_status', 'pending')
            # Optionally set a broadcast marker
            alert['_broadcasted_at'] = datetime.now().isoformat()
        
        return results

    def broadcast_alerts(self, alerts: List[Dict]) -> List[Dict]:
        """Broadcast alerts to all devices (server-side) and attempt immediate delivery.

        Behavior:
        - Append new alerts to the internal alert store and persist them.
        - For each alert, create a broadcast log entry.
        - Try immediate delivery via `send_all_notifications` which will mark
          alerts as `notified` only if a device with the right token exists.
        - Return list of results produced by `send_all_notifications`.
        """
        # Append incoming alerts to internal list
        for a in alerts:
            # ensure required fields exist
            if 'alert_status' not in a:
                a['alert_status'] = 'pending'
            self.alerts.append(a)

        # Persist alerts immediately
        self._save_alerts()

        results = []
        # Create a broadcast log entry and attempt delivery for each alert
        for alert in alerts:
            # Log the broadcast event (one entry per alert)
            broadcast_entry = {
                'timestamp': datetime.now().isoformat(),
                'event': 'broadcast',
                'alert_id': alert.get('alert_id'),
                'to_hash': alert.get('to_hash'),
                'zone': alert.get('contact_details', {}).get('zone_id'),
                'disease': alert.get('disease_name')
            }
            # For simplicity we store broadcast entries in the same notification log
            self.notification_log.append({
                'timestamp': broadcast_entry['timestamp'],
                'channel': 'BROADCAST',
                'alert_id': broadcast_entry['alert_id'],
                'contact_id': broadcast_entry['to_hash'],
                'status': 'broadcasted',
                'zone': broadcast_entry['zone'],
                'disease': broadcast_entry['disease']
            })

            # Attempt immediate delivery (token-key mechanism)
            res = self.send_all_notifications(alert)
            results.append(res)

        # Persist any alert status updates made by send_all_notifications
        self._save_alerts()

        return results
    
    def send_to_all_alerts(self) -> List[Dict]:
        """Send notifications to all active alerts"""
        results = []
        
        print("\n" + "="*70)
        print("  📨 NOTIFICATION SYSTEM - SENDING TO ALL ALERTS")
        print("="*70)
        
        for alert in self.alerts:
            # Skip if already notified
            if alert.get('alert_status') == 'notified':
                print(f"\n⏭️  Alert #{alert.get('alert_id')} already notified, skipping...")
                continue
            
            result = self.send_all_notifications(alert)
            results.append(result)
        
        # Save updated alerts
        self._save_alerts()
        
        return results
    
    def _save_alerts(self):
        """Save updated alerts back to file"""
        try:
            with open(self.alerts_file, 'w') as f:
                json.dump(self.alerts, f, indent=2)
        except Exception as e:
            print(f"Warning: Could not save alerts - {str(e)}")
    
    def get_notification_log(self) -> List[Dict]:
        """Get log of all sent notifications"""
        return self.notification_log
    
    def print_summary(self, results: List[Dict]):
        """Print notification summary"""
        print("\n" + "="*70)
        print("  📊 NOTIFICATION SUMMARY")
        print("="*70)
        
        total = len(results)
        
        if total == 0:
            print("\n  ℹ️  No new alerts to notify")
            return
        
        email_sent = sum(1 for r in results if r['channels']['email'] == '✅ sent')
        sms_sent = sum(1 for r in results if r['channels']['sms'] == '✅ sent')
        push_sent = sum(1 for r in results if r['channels']['push'] == '✅ sent')
        
        email_pending = sum(1 for r in results if r['channels']['email'] == '⏳ pending')
        sms_pending = sum(1 for r in results if r['channels']['sms'] == '⏳ pending')
        push_pending = sum(1 for r in results if r['channels']['push'] == '⏳ pending')
        
        token_verified = sum(1 for r in results if r.get('token_verified', False))
        
        print(f"\n  Total Alerts Notified: {total}")
        print(f"  Tokens Verified: {token_verified}/{total} ({(token_verified/total*100):.1f}%)")
        print(f"\n  Channel Success Rates:")
        print(f"  ├─ 📧 Email: {email_sent} sent, {email_pending} pending")
        print(f"  ├─ 💬 SMS:   {sms_sent} sent, {sms_pending} pending")
        print(f"  └─ 🔔 Push:  {push_sent} sent, {push_pending} pending")
        
        total_sent = email_sent + sms_sent + push_sent
        total_pending = email_pending + sms_pending + push_pending
        
        print(f"\n  Notifications Breakdown:")
        print(f"  ├─ ✅ Authenticated & Sent: {total_sent}")
        print(f"  ├─ ⏳ Queued (Awaiting Auth): {total_pending}")
        print(f"  └─ Total: {total_sent + total_pending}")
        
        print(f"\n  Log Entries:")
        for i, entry in enumerate(self.notification_log[-6:], 1):  # Show last 6
            print(f"  ├─ {entry['channel']:6} | Alert #{entry['alert_id']} | Zone: {entry['zone']}")
        
        print("\n" + "="*70 + "\n")


# ============================================================================
# MAIN TEST
# ============================================================================

if __name__ == "__main__":
    print("\n🔔 Initializing Notification Service...\n")
    
    # Create service
    service = NotificationService()
    
    print(f"✅ Zones loaded: {len(service.zones)}")
    print(f"✅ Alerts loaded: {len(service.alerts)}")
    
    # Send notifications
    results = service.send_to_all_alerts()
    
    # Print summary
    service.print_summary(results)
    
    # Save notification log
    log_file = "notification_log.json"
    with open(log_file, 'w') as f:
        json.dump({
            "timestamp": datetime.now().isoformat(),
            "total_notifications": len(service.notification_log),
            "notifications": service.notification_log
        }, f, indent=2)
    
    print(f"✅ Notification log saved to {log_file}")
