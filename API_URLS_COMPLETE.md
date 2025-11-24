# 📋 URLs Complètes de l'API - Epidemiological Detection System

## 🔗 Base URL

- **Local** : `http://localhost:8000`
- **Android Emulator** : `http://10.0.2.2:8000`
- **iOS Simulator** : `http://127.0.0.1:8000`
- **Production** : `http://10.102.1.254:8080`

---

## 📚 Documentation Interactive

- **Swagger UI** : `http://localhost:8000/docs`
- **ReDoc** : `http://localhost:8000/redoc`
- **OpenAPI JSON** : `http://localhost:8000/openapi.json`

---

## 🏠 Endpoints Généraux

### GET `/`
**Description** : Page d'accueil de l'API  
**Auth** : Aucune  
**URL** : `http://localhost:8000/`

**Exemple de réponse** :
```json
{
  "message": "Epidemic Detection System API",
  "version": "1.0.0",
  "routes": {
    "bracelet_scan": "/api/bracelet/scan",
    "epidemic_report": "/api/epidemic/case/report",
    "alerts": "/api/epidemic/alerts/active",
    "docs": "/docs"
  }
}
```

---

## 🔐 Bracelet / Authentification (`/api/bracelet`)

### GET `/api/bracelet/scan`
**Description** : Scanner un QR code et obtenir un token JWT  
**Auth** : Aucune (endpoint public)  
**Méthode** : GET  
**Paramètres** :
- `qr` (query string) : Contenu chiffré du QR code (format `iv:ct` ou `iv:ct:tag`)

**URL complète** : `http://localhost:8000/api/bracelet/scan?qr=<encrypted_qr_data>`

**Exemple** :
```
GET http://localhost:8000/api/bracelet/scan?qr=base64iv:base64encryptedpayload
```

**Réponse (succès)** :
```json
{
  "auth": "success",
  "contact_data": {
    "contact_id": "79",
    "from_hash": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
    "to_hash": "b45b876f54f0618f0142c43592eee58bf7e3bed847ec89835ba9f5e7e2464bae",
    "distance_meters": "2.59",
    "pos_id": "1",
    "detected_at": "2025-11-16 19:59:56.687213"
  },
  "session_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "Bearer",
  "expires_in": 900,
  "refresh_expires_in": 604800,
  "timestamp": "2025-11-16T19:59:56.687213"
}
```

---

### POST `/api/bracelet/token/refresh`
**Description** : Renouveler le token d'accès avec un refresh token  
**Auth** : Aucune  
**Méthode** : POST  
**Body** :
```json
{
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

**URL complète** : `http://localhost:8000/api/bracelet/token/refresh`

**Réponse** :
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "Bearer",
  "expires_in": 900,
  "timestamp": "2025-11-16T19:59:56.687213"
}
```

---

### GET `/api/bracelet/verify`
**Description** : Vérifier si un token est valide  
**Auth** : Bearer Token (requis)  
**Méthode** : GET  
**Headers** :
```
Authorization: Bearer <your_access_token>
```

**URL complète** : `http://localhost:8000/api/bracelet/verify`

**Réponse** :
```json
{
  "valid": true,
  "bracelet_id": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
  "contact_id": "79",
  "expires_at": "2025-11-16T20:14:56.687213",
  "message": "Token is valid"
}
```

---

### POST `/api/bracelet/logout`
**Description** : Déconnexion (révoquer le token)  
**Auth** : Bearer Token (requis)  
**Méthode** : POST  
**Headers** :
```
Authorization: Bearer <your_access_token>
```

**URL complète** : `http://localhost:8000/api/bracelet/logout`

**Réponse** :
```json
{
  "success": true,
  "message": "Logged out successfully. Token revoked.",
  "revoked_token": "eyJhbGciOiJIUzI1NiIs..."
}
```

---

## 🦠 Gestion Épidémique (`/api/epidemic`)

### POST `/api/epidemic/case/report`
**Description** : Reporter un nouveau cas d'épidémie confirmé  
**Auth** : Aucune (peut être protégé en production)  
**Méthode** : POST  
**Body** :
```json
{
  "from_hash": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
  "disease_name": "COVID-19",
  "severity": "moderate"
}
```

**URL complète** : `http://localhost:8000/api/epidemic/case/report`

**Réponse** :
```json
{
  "case_id": 1734395996,
  "disease_name": "COVID-19",
  "from_hash": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
  "alerts_created": 5,
  "severity": "moderate",
  "created_at": "2025-11-16T19:59:56.687213"
}
```

---

### GET `/api/epidemic/alerts/active`
**Description** : Récupérer les alertes actives  
**Auth** : Aucune (peut être protégé en production)  
**Méthode** : GET  
**Paramètres optionnels** :
- `to_hash` (query string) : Filtrer par hash de contact

**URL complète** : 
- Toutes les alertes : `http://localhost:8000/api/epidemic/alerts/active`
- Filtrées : `http://localhost:8000/api/epidemic/alerts/active?to_hash=b45b876f54f0618f0142c43592eee58bf7e3bed847ec89835ba9f5e7e2464bae`

**Réponse** :
```json
{
  "alerts": [
    {
      "alert_id": 1,
      "to_hash": "b45b876f54f0618f0142c43592eee58bf7e3bed847ec89835ba9f5e7e2464bae",
      "disease_name": "COVID-19",
      "severity": "moderate",
      "exposure_risk": "high",
      "alert_status": "pending",
      "contact_details": {
        "start_time": "2025-11-16 18:00:00",
        "end_time": "2025-11-16 18:15:00",
        "duration_min": 15.0,
        "avg_distance_m": 1.5,
        "min_distance_m": 0.8,
        "max_distance_m": 2.5,
        "ping_count": 30,
        "zone_id": 1
      },
      "created_at": "2025-11-16T19:59:56.687213",
      "notified_at": null
    }
  ],
  "total": 1
}
```

---

### GET `/api/epidemic/alerts/all`
**Description** : Récupérer toutes les alertes (avec filtrage optionnel)  
**Auth** : Aucune  
**Méthode** : GET  
**Paramètres optionnels** :
- `status_filter` (query string) : `pending`, `notified`, `acknowledged`, `doctor_visited`, `cleared`

**URL complète** :
- Toutes : `http://localhost:8000/api/epidemic/alerts/all`
- Filtrées : `http://localhost:8000/api/epidemic/alerts/all?status_filter=notified`

**Réponse** :
```json
{
  "alerts": [...],
  "total": 10,
  "summary": {
    "total": 10,
    "by_status": {
      "pending": 2,
      "notified": 5,
      "acknowledged": 3
    },
    "by_risk_level": {
      "high": 5,
      "medium": 3,
      "low": 2
    },
    "by_disease": {
      "COVID-19": 8,
      "Grippe": 2
    }
  }
}
```

---

### POST `/api/epidemic/alerts/{alert_id}/acknowledge`
**Description** : Confirmer qu'une alerte a été prise en compte  
**Auth** : Aucune  
**Méthode** : POST  
**Body** :
```json
{
  "acknowledged": true
}
```

**URL complète** : `http://localhost:8000/api/epidemic/alerts/1/acknowledge`

**Réponse** :
```json
{
  "success": true,
  "message": "Alert acknowledged. Please visit a doctor within 24 hours.",
  "alert_id": 1,
  "new_status": "acknowledged"
}
```

---

### POST `/api/epidemic/alerts/{alert_id}/doctor-visit`
**Description** : Confirmer une visite médicale  
**Auth** : Aucune  
**Méthode** : POST  
**URL complète** : `http://localhost:8000/api/epidemic/alerts/1/doctor-visit`

**Réponse** :
```json
{
  "success": true,
  "message": "Doctor visit confirmed. Your status has been updated.",
  "alert_id": 1,
  "new_status": "doctor_visited",
  "visit_date": "2025-11-16T20:30:00.000000"
}
```

---

### GET `/api/epidemic/case/{case_id}/contacts`
**Description** : Récupérer tous les contacts d'un cas  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/epidemic/case/1734395996/contacts`

**Réponse** :
```json
{
  "case_id": 1734395996,
  "disease_name": "COVID-19",
  "contacts": [...],
  "total": 5
}
```

---

### GET `/api/epidemic/stats`
**Description** : Statistiques épidémiologiques globales  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/epidemic/stats`

**Réponse** :
```json
{
  "total_alerts": 50,
  "by_status": {
    "pending": 10,
    "notified": 20,
    "acknowledged": 15,
    "doctor_visited": 5
  },
  "by_disease": {
    "COVID-19": 40,
    "Grippe": 10
  },
  "by_risk": {
    "high": 25,
    "medium": 15,
    "low": 10
  },
  "doctor_visit_count": 5,
  "doctor_visit_rate": 10.0
}
```

---

## 📢 Notifications (`/api/notifications`)

### GET `/api/notifications/zones`
**Description** : Obtenir toutes les zones avec leurs adresses MAC  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/zones`

**Réponse** :
```json
{
  "zone_1": {
    "zone_id": 1,
    "name": "Hall Principal",
    "mac": "48:e7:29:97:de:f0"
  },
  "zone_2": {
    "zone_id": 2,
    "name": "Zone Quarantaine",
    "mac": "48:e7:29:97:de:f1"
  }
}
```

---

### GET `/api/notifications/zones/{zone_id}`
**Description** : Obtenir une zone par ID  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/zones/1`

---

### GET `/api/notifications/zones/mac/{mac_address}`
**Description** : Obtenir une zone par adresse MAC  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/zones/mac/48:e7:29:97:de:f0`

---

### POST `/api/notifications/send/{alert_id}`
**Description** : Envoyer une notification pour une alerte spécifique  
**Auth** : Aucune  
**Méthode** : POST  
**URL complète** : `http://localhost:8000/api/notifications/send/1`

**Réponse** :
```json
{
  "alert_id": "1",
  "contact_id": "b45b876f...",
  "timestamp": "2025-11-16T20:00:00",
  "channels": {
    "email": "sent",
    "sms": "sent",
    "push": "pending"
  }
}
```

---

### POST `/api/notifications/send-all`
**Description** : Envoyer des notifications pour toutes les alertes actives  
**Auth** : Aucune  
**Méthode** : POST  
**URL complète** : `http://localhost:8000/api/notifications/send-all`

---

### GET `/api/notifications/alerts/{alert_id}/channels`
**Description** : Obtenir les canaux de notification pour une alerte  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/alerts/1/channels`

---

### GET `/api/notifications/log`
**Description** : Obtenir le journal des notifications  
**Auth** : Aucune  
**Méthode** : GET  
**Paramètres optionnels** :
- `limit` (query string) : Nombre maximum d'entrées (défaut: 50)

**URL complète** : `http://localhost:8000/api/notifications/log?limit=100`

---

### GET `/api/notifications/log/by-channel/{channel}`
**Description** : Obtenir le journal filtré par canal  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/log/by-channel/email`

---

### GET `/api/notifications/stats`
**Description** : Statistiques du système de notifications  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/stats`

---

### POST `/api/notifications/test`
**Description** : Tester le système de notifications  
**Auth** : Aucune  
**Méthode** : POST  
**URL complète** : `http://localhost:8000/api/notifications/test`

---

### GET `/api/notifications/health`
**Description** : Vérification de santé du service de notifications  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/health`

---

### POST `/api/notifications/batch/send`
**Description** : Envoyer des notifications pour plusieurs alertes  
**Auth** : Aucune  
**Méthode** : POST  
**Body** :
```json
["1", "2", "3"]
```

**URL complète** : `http://localhost:8000/api/notifications/batch/send`

---

### GET `/api/notifications/summary`
**Description** : Résumé complet du système de notifications  
**Auth** : Aucune  
**Méthode** : GET  
**URL complète** : `http://localhost:8000/api/notifications/summary`

---

## 📝 Exemples d'Utilisation avec cURL

### Scanner un QR Code
```bash
curl "http://localhost:8000/api/bracelet/scan?qr=base64iv:base64encryptedpayload"
```

### Reporter un cas
```bash
curl -X POST "http://localhost:8000/api/epidemic/case/report" \
  -H "Content-Type: application/json" \
  -d '{
    "from_hash": "60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626",
    "disease_name": "COVID-19",
    "severity": "moderate"
  }'
```

### Obtenir les alertes actives
```bash
curl "http://localhost:8000/api/epidemic/alerts/active"
```

### Vérifier un token
```bash
curl -X GET "http://localhost:8000/api/bracelet/verify" \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

---

## 🔒 Authentification

La plupart des endpoints de `/api/bracelet` nécessitent un **Bearer Token** dans le header :

```
Authorization: Bearer <your_jwt_token>
```

Pour obtenir un token :
1. Scanner un QR code via `/api/bracelet/scan`
2. Utiliser le `session_token` retourné dans les requêtes suivantes
3. Renouveler avec `/api/bracelet/token/refresh` si le token expire

---

**Documentation complète disponible sur** : `http://localhost:8000/docs` 🚀

