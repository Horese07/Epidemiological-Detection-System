# Token-Based Notification System

## Overview

The notification system broadcasts alert messages to all devices, but only the device holding the correct token (the token acts like a key tied to the exposed person) will accept, decrypt or display the notification. The server records and logs broadcasts; token validation determines which device actually receives the actionable alert.

## Architecture

### Key Components

1. **NotificationService** (`services/notification_service.py`)
   - Manages notification sending across all channels
   - Verifies recipient tokens before delivery
   - Logs all notification attempts

2. **Notification API** (`api/notifications.py`)
   - 12+ endpoints for managing notifications
   - Token verification on each request
   - RESTful interface for notification operations

3. **Zone Integration** (`locations_info.json`)
   - 5 zones with MAC addresses
   - Links recipients to physical locations
   - Used for alert context and tracing

## How It Works

### 1. Alert Generation Flow

```
Case Report (from_hash)
    ↓
Find Exposed Contacts (real contacts)
    ↓
Create Alerts (with risk assessment)
    ↓
Broadcast Notification (sent to all devices)
    ↓
Device Token Check: only device with matching token accepts the alert
```

### 2. Token Verification Process

to_hash = alert['to_hash']
When an alert is created for an exposed contact the server broadcasts a notification message (or creates a broadcast record). The server persists the alert with `alert_status: "pending"` and logs the broadcast. Devices receiving the broadcast check locally whether they hold a token that matches the intended recipient; only the device whose token corresponds to the exposed person will accept and display the alert. When a device accepts delivery (or the server verifies delivery for that token), the alert is updated to `alert_status: "notified"` and `notified_at` is set.

Example (conceptual):

```python
# Server-side: create and broadcast notification
alert_payload = { 'alert_id': alert_id, 'to_hash': to_hash, 'disease': disease, 'risk': risk }
broadcast_to_all_devices(alert_payload)
log_broadcast(alert_payload)

# Device-side (pseudo): upon receiving broadcast
def on_broadcast_received(payload, device_token):
    # device_token is the token stored on this device (from QR/JWT)
    if token_matches_contact(device_token, payload['to_hash']):
        display_notification(payload)
    else:
        # ignore or store for audit only
        pass
```

### 3. Authentication Sources

Tokens come from the **bracelet scanning workflow**:

```
QR Code Scan
    ↓
Decrypt QR Payload (AES)
    ↓
Identify Contact
    ↓
Generate JWT Tokens (access + refresh)
    ↓
Store in contacts_db.json
    ↓
Notification System Verifies Against contacts_db.json
```

## Notification Channels

### Email Channel
- **Status**: Broadcasted (server) — accepted/displayed only by matching token
- **Authentication**: Token-based (device checks token)
- **Payload**: HTML formatted alert with medical guidance

### SMS Channel
- **Status**: Broadcasted (server) — accepted/displayed only by matching token
- **Authentication**: Token-based (device checks token)
- **Message**: Compact alert (~160 chars)

### Push Notification Channel
- **Status**: Broadcasted (server) — accepted/displayed only by matching token
- **Authentication**: Token-based (device checks token)
- **Format**: Title + Body + Deep link
- **Delivery**: Device accepts when token matches

## API Endpoints

### Send Notifications

```
POST /api/notifications/send/{alert_id}
```
Send notification for a specific alert to authenticated user.

```
POST /api/notifications/send-all
```
Send notifications to all active alerts with verified tokens.

### Deliver Pending Broadcasts

```http
POST /api/notifications/deliver-pending
Content-Type: application/json
{
    "device_token": "<token>",
    "contact_hash": "<to_hash>"
}
```

This endpoint allows a device that obtained a token after broadcasts were issued to request delivery of any pending alerts for its `contact_hash`. The server will verify the token, attempt delivery for matching pending broadcasts, update `active_alerts.json` (set `alert_status: "notified"` and `notified_at`) and log the result.

### View Notifications

```
GET /api/notifications/log
```
Get notification sending history.

```
GET /api/notifications/log/by-channel/{channel}
```
Filter log by channel (email, sms, push).

### System Status

```
GET /api/notifications/health
```
Check notification service health.

```
GET /api/notifications/stats
```
Get notification statistics and metrics.

```
GET /api/notifications/summary
```
Get comprehensive system summary.

### Zone Management

```
GET /api/notifications/zones
```
Get all zones with MAC addresses.

```
GET /api/notifications/zones/{zone_id}
```
Get specific zone details.

```
GET /api/notifications/zones/mac/{mac_address}
```
Get zone by MAC address.

## Data Models

### Alert Structure
```json
{
    "alert_id": "1765441522033",
    "case_id": "case_123",
    "to_hash": "490c8d13a5c8b05c...",
    "exposure_risk": "medium",
    "disease_name": "COVID-19",
    "severity": "moderate",
    "alert_status": "pending",  /* initial state after broadcast */
    "contact_details": {
        "duration_min": 4.1,
        "min_distance_m": 1.59,
        "zone_id": 1,
        "start_time": "2025-11-21T10:30:00"
    }
}
```

### Zone Structure
```json
{
  "zone_id": 1,
  "name": "Hall Principal",
  "mac": "48:e7:29:97:de:f0"
}
```

### Notification Log Entry
```json
{
  "timestamp": "2025-11-21T10:35:00.123456",
  "channel": "EMAIL",
  "contact_id": "490c8d13a5c8b05c",
  "alert_id": "1765441522033",
  "status": "pending_auth",
  "zone": "Hall Principal",
  "disease": "COVID-19",
  "payload": {
    "alert_id": "1765441522033",
    "to_hash": "490c8d13a5c8b05c",
    "disease": "COVID-19",
    "risk_level": "MEDIUM",
    "zone": "Hall Principal",
    "requires_auth": false
  }
}
```

## Token Verification Logic

### Contact Database
The system checks `contacts_db.json` for contact tokens:

```json
{
  "contact_hash_1": {
    "contact_hash": "490c8d13a5c8b05c...",
    "bracelet_id": "BR001",
    "name": "Patient Name"
  }
}
```

### Verification Process
```python
def verify_recipient_token(contact_id: str) -> bool:
    """Check if contact exists in contacts database"""
    for contact_hash, contact_data in contacts.items():
        if contact_hash.startswith(contact_id[:12]):
            return True  # Contact has valid token
    return False  # No token found
```

## Notification Status Workflow

### States

| Status | Meaning | Next State |
|--------|---------|-----------|
| `pending_auth` | ⏳ Broadcast recorded; awaiting token acceptance/delivery | → `sent`/`notified` (when device accepts) |
| `sent`/`notified` | ✅ Notification accepted by authenticated device | → (final) |
| `acknowledged` | 👤 User acknowledged receipt | → (final) |
| `doctor_visited` | 🏥 User confirmed medical visit | → (final) |

### State Transitions
```
Alert Created (persisted as `pending`)
    ↓
Broadcast Recorded (server logs the broadcast)
    ↓
Device Token Check / Deliver Pending?
    ├─ If device has token and accepts → mark `notified` / `notified_at`
    └─ Otherwise → remains `pending` until device requests delivery or re-evaluation

When User Scans QR:
    └─ Token Generated → Device may call `POST /api/notifications/deliver-pending` to retrieve pending broadcasts and trigger delivery
```

## Testing

### Run Complete Test Suite
```bash
python test_notification_system.py
```

**Expected Output**: 11/11 tests passing ✅
- Zone data validation
- Alert structure verification
- MAC address mapping
- Token verification system
- Multi-channel notification pipeline
- Notification logging
- Zone name lookup
- System statistics

Add test cases for `deliver-pending` flow:
- Device obtains token → POST `/api/notifications/deliver-pending` → server marks matching pending alerts as `notified` and logs deliveries.

## Example Flow

### Scenario: COVID-19 Case with 2 Exposed Contacts

```
1. CASE REPORT
   POST /api/epidemic/case/report
   {
     "from_hash": "infected_patient_hash",
     "disease_name": "COVID-19",
     "severity": "moderate"
   }

2. FIND EXPOSED CONTACTS
   Query contacts_db.json for real contacts
   Found: 2 people had ≥2 min contact

3. CREATE ALERTS
   Alert 1: for contact_A (MEDIUM risk)
   Alert 2: for contact_B (MEDIUM risk)

4. BROADCAST NOTIFICATION
    For each created alert the server broadcasts a notification message (or records it in logs). All devices receive the broadcast channel, but only the device that holds the token matching the alert's `to_hash` will accept and present the notification.

5. TOKEN-KEY CHECK (Device-side)
    - `contact_A` has the token that matches `to_hash` → device accepts and displays the alert
    - `contact_B` does not have the token → device ignores the alert (it remains a server broadcast record)

6. WHEN A DEVICE LATER SCANS A QR (TOKEN GENERATED)
    - If a device obtains the correct token after the broadcast, the system can optionally re-evaluate recent broadcasts and deliver stored alerts to the newly authenticated device (implementation detail).

7. FINAL STATE
    - Devices with matching tokens will have received actionable notifications; other devices will have ignored them.
```

## Configuration

No external service credentials required!

**All system uses only:**
- Data from `contacts_db.json` (tokens from QR scanning)
- Zone information from `locations_info.json`
- Alert data from `active_alerts.json`

**Benefits:**
- ✅ No SMTP/email server needed
- ✅ No Twilio account needed
- ✅ No Firebase credentials needed
- ✅ Fully self-contained
- ✅ Token-based security
- ✅ Works offline

## Security Features

1. **Token Verification**
   - Only contacts with valid tokens in database can receive notifications
   - Token generated during QR scan process
   - Independent verification per contact

2. **Zone-Based Tracking**
   - MAC addresses link contacts to physical locations
   - Zone information provides context for alerts
   - Aids in retrospective outbreak tracing

3. **Status Logging**
   - All notification attempts logged
   - Track which contacts received alerts
   - Audit trail for epidemiological investigations

## Future Enhancements

### Real Channel Integration
When ready to integrate real services:
- Email: Replace with SendGrid/SMTP
- SMS: Replace with Twilio API
- Push: Replace with Firebase Cloud Messaging

### Database Migration
- Move from JSON files to Azure SQL
- Use epidemic_schema.sql triggers for automation
- Enable real-time notifications

### Advanced Features
- Notification delivery confirmation
- Read receipts
- Multi-language support
- Custom alert templates
- Notification scheduling
- Batch notification optimization

## Troubleshooting

### Notifications Not Sending
Check:
1. Contact in `contacts_db.json`? (`verify_recipient_token()`)
2. Alert created with correct `to_hash`?
3. Alert in `active_alerts.json`?
4. Token not revoked in `token_blacklist.json`?

### Missing Zone Information
Check:
1. `zone_id` in alert `contact_details`?
2. Zone exists in `locations_info.json`?
3. MAC address correct?

### Token Issues
1. QR scanned? (generates token)
2. Contact hash matches alert `to_hash`?
3. Token not in blacklist?

## Summary

The token-based notification system provides:
- ✅ **Security**: Only authenticated users receive notifications
- ✅ **Simplicity**: No external dependencies needed
- ✅ **Tracking**: Complete audit trail of all notifications
- ✅ **Integration**: Works with existing QR + JWT authentication
- ✅ **Scalability**: Queues notifications until authentication
- ✅ **Flexibility**: Can be extended with real APIs when needed
