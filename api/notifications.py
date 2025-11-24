"""
Notification API Endpoints
Routes for managing and sending notifications via multiple channels
"""

from fastapi import APIRouter, HTTPException, Depends
from typing import List, Optional, Dict
from datetime import datetime
from pydantic import BaseModel
from services.notification_service import NotificationService

router = APIRouter(prefix="/api/notifications", tags=["notifications"])

# Global service instance
notification_service = NotificationService()


# ============================================================================
# MODELS
# ============================================================================

class NotificationChannel(BaseModel):
    """Notification channel status"""
    channel: str  # email, sms, push
    status: str   # sent, failed, pending
    timestamp: str


class NotificationResult(BaseModel):
    """Result of notification sending"""
    alert_id: str
    contact_id: str
    timestamp: str
    channels: Dict[str, str]


class ZoneInfo(BaseModel):
    """Zone information with MAC address"""
    zone_id: int
    name: str
    mac: str


# ============================================================================
# ENDPOINTS
# ============================================================================

@router.get("/zones", response_model=Dict[str, ZoneInfo])
async def get_zones():
    """
    Get all zones with their MAC addresses
    
    Returns:
        Dictionary of zone information with MAC addresses
    """
    zones_response = {}
    for zone_key, zone_data in notification_service.zones.items():
        zones_response[zone_key] = ZoneInfo(
            zone_id=zone_data.get('zone_id'),
            name=zone_data.get('name'),
            mac=zone_data.get('mac')
        )
    
    return zones_response


@router.get("/zones/{zone_id}")
async def get_zone_by_id(zone_id: int):
    """
    Get zone information by zone ID
    
    Args:
        zone_id: The zone identifier
        
    Returns:
        Zone information including MAC address
    """
    zone_name = notification_service.get_zone_name_by_id(zone_id)
    
    if zone_name == 'Unknown Zone':
        raise HTTPException(status_code=404, detail="Zone not found")
    
    for zone_data in notification_service.zones.values():
        if zone_data.get('zone_id') == zone_id:
            return zone_data
    
    raise HTTPException(status_code=404, detail="Zone not found")


@router.get("/zones/mac/{mac_address}")
async def get_zone_by_mac(mac_address: str):
    """
    Get zone information by MAC address
    
    Args:
        mac_address: The MAC address (format: XX:XX:XX:XX:XX:XX)
        
    Returns:
        Zone information for the given MAC address
    """
    zone = notification_service.get_zone_by_mac(mac_address)
    
    if not zone:
        raise HTTPException(status_code=404, detail="Zone with this MAC not found")
    
    return zone


@router.post("/send/{alert_id}")
async def send_notification(alert_id: str) -> NotificationResult:
    """
    Send notification for a specific alert
    
    Args:
        alert_id: The alert identifier
        
    Returns:
        Result of notification sending (status for each channel)
    """
    # Find alert
    alert = None
    for a in notification_service.alerts:
        if a.get('alert_id') == alert_id:
            alert = a
            break
    
    if not alert:
        raise HTTPException(status_code=404, detail="Alert not found")
    
    # Send notifications
    result = notification_service.send_all_notifications(alert)
    
    return NotificationResult(**result)


@router.post("/send-all")
async def send_all_notifications() -> Dict:
    """
    Send notifications to all active alerts
    
    Returns:
        Summary of notifications sent
    """
    results = notification_service.send_to_all_alerts()
    
    return {
        "timestamp": datetime.now().isoformat(),
        "total_alerts": len(notification_service.alerts),
        "notifications_sent": len(results),
        "results": results
    }


@router.get("/alerts/{alert_id}/channels")
async def get_notification_channels(alert_id: str) -> Dict[str, str]:
    """
    Get notification channels for an alert
    
    Args:
        alert_id: The alert identifier
        
    Returns:
        Available notification channels and their status
    """
    alert = None
    for a in notification_service.alerts:
        if a.get('alert_id') == alert_id:
            alert = a
            break
    
    if not alert:
        raise HTTPException(status_code=404, detail="Alert not found")
    
    return {
        "email": "available",
        "sms": "available",
        "push": "available",
        "status": alert.get('alert_status', 'pending')
    }


@router.get("/log")
async def get_notification_log(limit: int = 50) -> Dict:
    """
    Get notification sending log
    
    Args:
        limit: Maximum number of log entries to return
        
    Returns:
        Notification log with recent entries
    """
    log = notification_service.get_notification_log()
    
    return {
        "timestamp": datetime.now().isoformat(),
        "total_logged": len(log),
        "recent": log[-limit:] if log else []
    }


@router.get("/log/by-channel/{channel}")
async def get_notification_log_by_channel(channel: str) -> Dict:
    """
    Get notification log filtered by channel
    
    Args:
        channel: Notification channel (email, sms, push)
        
    Returns:
        Log entries for the specified channel
    """
    log = notification_service.get_notification_log()
    filtered = [entry for entry in log if entry['channel'].lower() == channel.lower()]
    
    return {
        "timestamp": datetime.now().isoformat(),
        "channel": channel,
        "total": len(filtered),
        "entries": filtered
    }


@router.get("/stats")
async def get_notification_statistics() -> Dict:
    """
    Get notification system statistics
    
    Returns:
        Statistics about notification system
    """
    log = notification_service.get_notification_log()
    
    # Count by channel
    channels = {}
    for entry in log:
        channel = entry['channel']
        channels[channel] = channels.get(channel, 0) + 1
    
    # Count by status
    statuses = {}
    for entry in log:
        status = entry['status']
        statuses[status] = statuses.get(status, 0) + 1
    
    # Unique alerts
    alerts_notified = len(set(entry['alert_id'] for entry in log))
    
    return {
        "timestamp": datetime.now().isoformat(),
        "total_notifications": len(log),
        "total_alerts_notified": alerts_notified,
        "by_channel": channels,
        "by_status": statuses,
        "zones_available": len(notification_service.zones),
        "alerts_available": len(notification_service.alerts)
    }


@router.post("/test")
async def test_notification_system() -> Dict:
    """
    Test the notification system with a sample alert
    
    Returns:
        Test results
    """
    if not notification_service.alerts:
        raise HTTPException(status_code=400, detail="No alerts available for testing")
    
    # Use first alert for testing
    test_alert = notification_service.alerts[0]
    
    result = notification_service.send_all_notifications(test_alert)
    
    return {
        "timestamp": datetime.now().isoformat(),
        "test_alert_id": test_alert.get('alert_id'),
        "test_contact": test_alert.get('to_hash')[:16],
        "channels_tested": 3,
        "results": result
    }


@router.get("/health")
async def health_check() -> Dict:
    """
    Health check for notification service
    
    Returns:
        Service health status
    """
    return {
        "service": "notification",
        "status": "healthy",
        "timestamp": datetime.now().isoformat(),
        "zones_loaded": len(notification_service.zones),
        "alerts_loaded": len(notification_service.alerts),
        "channels_available": ["email", "sms", "push"]
    }


# ============================================================================
# BATCH OPERATIONS
# ============================================================================

@router.post("/batch/send")
async def batch_send_notifications(alert_ids: List[str]) -> Dict:
    """
    Send notifications for multiple alerts
    
    Args:
        alert_ids: List of alert identifiers
        
    Returns:
        Results for each alert
    """
    results = []
    
    for alert_id in alert_ids:
        # Find alert
        alert = None
        for a in notification_service.alerts:
            if a.get('alert_id') == alert_id:
                alert = a
                break
        
        if alert:
            result = notification_service.send_all_notifications(alert)
            results.append(result)
    
    return {
        "timestamp": datetime.now().isoformat(),
        "requested": len(alert_ids),
        "processed": len(results),
        "results": results
    }


@router.get("/summary")
async def get_notification_summary() -> Dict:
    """
    Get comprehensive notification system summary
    
    Returns:
        Summary including zones, alerts, and statistics
    """
    log = notification_service.get_notification_log()
    
    zones_data = {}
    for zone_key, zone_data in notification_service.zones.items():
        zones_data[zone_key] = {
            "id": zone_data.get('zone_id'),
            "name": zone_data.get('name'),
            "mac": zone_data.get('mac')
        }
    
    return {
        "timestamp": datetime.now().isoformat(),
        "system": {
            "zones": len(notification_service.zones),
            "alerts": len(notification_service.alerts),
            "notifications_logged": len(log)
        },
        "zones": zones_data,
        "channels": ["email", "sms", "push"],
        "status": "operational"
    }
