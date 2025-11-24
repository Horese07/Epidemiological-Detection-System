# 🚀 URLs Rapides de l'API

## Base URL (Local)
```
http://localhost:8000
```

## 📋 URLs Principales

### 🔐 Authentification / Bracelet
```
GET  http://localhost:8000/api/bracelet/scan?qr=<encrypted_qr>
POST http://localhost:8000/api/bracelet/token/refresh
GET  http://localhost:8000/api/bracelet/verify
POST http://localhost:8000/api/bracelet/logout
```

### 🦠 Épidémique
```
POST http://localhost:8000/api/epidemic/case/report
GET  http://localhost:8000/api/epidemic/alerts/active
GET  http://localhost:8000/api/epidemic/alerts/active?to_hash=<hash>
GET  http://localhost:8000/api/epidemic/alerts/all
GET  http://localhost:8000/api/epidemic/alerts/all?status_filter=notified
POST http://localhost:8000/api/epidemic/alerts/{alert_id}/acknowledge
POST http://localhost:8000/api/epidemic/alerts/{alert_id}/doctor-visit
GET  http://localhost:8000/api/epidemic/case/{case_id}/contacts
GET  http://localhost:8000/api/epidemic/stats
```

### 📢 Notifications
```
GET  http://localhost:8000/api/notifications/zones
GET  http://localhost:8000/api/notifications/zones/{zone_id}
GET  http://localhost:8000/api/notifications/zones/mac/{mac_address}
POST http://localhost:8000/api/notifications/send/{alert_id}
POST http://localhost:8000/api/notifications/send-all
GET  http://localhost:8000/api/notifications/log
GET  http://localhost:8000/api/notifications/stats
GET  http://localhost:8000/api/notifications/health
```

### 📚 Documentation
```
GET  http://localhost:8000/
GET  http://localhost:8000/docs
GET  http://localhost:8000/redoc
GET  http://localhost:8000/openapi.json
```

---

## Exemples avec cURL

### Scanner QR
```bash
curl "http://localhost:8000/api/bracelet/scan?qr=base64iv:base64encrypted"
```

### Reporter un cas
```bash
curl -X POST "http://localhost:8000/api/epidemic/case/report" \
  -H "Content-Type: application/json" \
  -d '{"from_hash":"abc123...","disease_name":"COVID-19","severity":"moderate"}'
```

### Alertes actives
```bash
curl "http://localhost:8000/api/epidemic/alerts/active"
```

### Statistiques
```bash
curl "http://localhost:8000/api/epidemic/stats"
```

---

Pour plus de détails, voir **API_URLS_COMPLETE.md** 📖

