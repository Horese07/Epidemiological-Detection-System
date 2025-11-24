# 🔐 JWT Token Authentication Workflow

## Vue d'ensemble

Ce document décrit le flux complet d'authentification JWT avec refresh tokens, token revocation et blacklist.

---

## 📋 Endpoints

### 1. **Scan QR Code** - Obtenir Tokens
```http
GET /api/bracelet/scan?qr=<encrypted_string>
```

**Paramètres:**
- `qr` (string): Chaîne chiffrée du QR code

**Réponse:**
```json
{
  "auth": "success",
  "contact_data": {
    "contact_id": "79",
    "from_hash": "60f335...",
    "to_hash": "b45b8...",
    "distance_meters": 2.59,
    "pos_id": 1,
    "detected_at": "2025-11-16 19:59:56.687213"
  },
  "session_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "Bearer",
  "expires_in": 900,
  "refresh_expires_in": 604800,
  "timestamp": "2025-11-21T12:30:45.123456"
}
```

---

### 2. **Refresh Token** - Renouveler sans Rescanner
```http
POST /api/bracelet/token/refresh
Content-Type: application/json

{
  "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

**Réponse:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "Bearer",
  "expires_in": 900,
  "timestamp": "2025-11-21T12:45:30.654321"
}
```

---

### 3. **Verify Token** - Vérifier la Validité
```http
GET /api/bracelet/verify
Authorization: Bearer <access_token>
```

**Réponse (valide):**
```json
{
  "valid": true,
  "bracelet_id": "60f335...",
  "contact_id": "79",
  "expires_at": "2025-11-21T12:45:45.123456",
  "message": "Token is valid"
}
```

**Réponse (invalide/expiré):**
```json
{
  "valid": false,
  "message": "Token has been revoked",
  "error": "Token has been revoked"
}
```

---

### 4. **Logout** - Révoquer le Token
```http
POST /api/bracelet/logout
Authorization: Bearer <access_token>
```

**Réponse:**
```json
{
  "success": true,
  "message": "Logged out successfully. Token revoked.",
  "revoked_token": "eyJhbGciOiJIUzI1Ni..."
}
```

---

## 🔄 Flux Complet

```
┌──────────────┐
│   Frontend   │
└──────┬───────┘
       │
       ├─────────────────────────────────────────┐
       │                                         │
       │ 1️⃣ SCAN QR CODE                        │
       │    GET /api/bracelet/scan?qr=...        │
       │                                         │
       ├────────────────────────────────────────→│ Backend
       │                                         │
       │ 2️⃣ RÉCEPTIONE ACCESS_TOKEN             │ (Génère tokens)
       │    + REFRESH_TOKEN                      │
       │                                         │
       │←────────────────────────────────────────┤
       │                                         │
       │ localStorage.setItem(                   │
       │   'access_token',                       │
       │   response.session_token                │
       │ )                                       │
       │ localStorage.setItem(                   │
       │   'refresh_token',                      │
       │   response.refresh_token                │
       │ )                                       │
       │                                         │
       ├─────────────────────────────────────────┐
       │                                         │
       │ 3️⃣ APPELS AUTHENTIFIÉS                 │
       │    GET /api/epidemic/alerts/active      │
       │    Header: Authorization: Bearer ...    │
       │                                         │
       ├────────────────────────────────────────→│
       │                                         │
       │ 4️⃣ VERIFY TOKEN (opt.)                 │
       │    GET /api/bracelet/verify             │
       │                                         │
       │←────────────────────────────────────────┤
       │    {"valid": true, ...}                 │
       │                                         │
       ├─────────────────────────────────────────┐
       │                                         │
       │ 5️⃣ TOKEN EXPIRE (15 min)               │
       │    POST /api/bracelet/token/refresh     │
       │    {"refresh_token": "..."}             │
       │                                         │
       ├────────────────────────────────────────→│
       │                                         │
       │ 6️⃣ REÇOIT NOUVEAU ACCESS_TOKEN        │
       │                                         │
       │←────────────────────────────────────────┤
       │    {"access_token": "...", ...}         │
       │                                         │
       │ localStorage.setItem(                   │
       │   'access_token',                       │
       │   new_token                             │
       │ )                                       │
       │                                         │
       ├─────────────────────────────────────────┐
       │                                         │
       │ 7️⃣ LOGOUT                              │
       │    POST /api/bracelet/logout            │
       │                                         │
       ├────────────────────────────────────────→│
       │                                         │
       │ 8️⃣ TOKEN REVOQUÉ (blacklist)           │
       │                                         │
       │←────────────────────────────────────────┤
       │    {"success": true, ...}               │
       │                                         │
       │ localStorage.removeItem('access_token') │
       │ localStorage.removeItem('refresh_token')│
       │                                         │
       └──────────────────────────────────────────
```

---

## 🔒 Structure du JWT Token

**Access Token (15 min):**
```json
{
  "sub": "60f335...",           // Subject (bracelet_id)
  "contact_id": "79",           // Contact ID
  "iat": 1732208400,            // Issued at (timestamp)
  "exp": 1732209300             // Expires (timestamp)
}
```

**Refresh Token (7 jours):**
```json
{
  "sub": "60f335...",           // Subject (bracelet_id)
  "contact_id": "79",           // Contact ID
  "type": "refresh",            // Token type
  "iat": 1732208400,
  "exp": 1732813200
}
```

---

## 📁 Token Blacklist

Les tokens révoqués sont stockés dans `token_blacklist.json`:

```json
[
  "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiI2MGYzMzUuLi4iLCJleHAiOjE3MzIyMDkzMDB9.kSflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c",
  "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJhMWIyYzMuLi4iLCJleHAiOjE3MzIyMTAwMDB9.anotherSignedToken...",
  ...
]
```

Lors du logout:
1. ✅ Vérifier le token est valide
2. ✅ Ajouter à la blacklist
3. ✅ Répondre avec succès

Lors du verify:
1. ✅ Vérifier token dans blacklist
2. ❌ Si blacklisted → "Token has been revoked"

---

## 💻 Exemple Frontend (JavaScript)

```javascript
// 1. Scan QR et sauvegarder les tokens
async function scanQR(qrText) {
  const response = await fetch(
    `http://localhost:8000/api/bracelet/scan?qr=${encodeURIComponent(qrText)}`
  );
  const data = await response.json();
  
  localStorage.setItem('access_token', data.session_token);
  localStorage.setItem('refresh_token', data.refresh_token);
  localStorage.setItem('token_expiry', Date.now() + data.expires_in * 1000);
  
  console.log('✅ Logged in successfully');
  return data;
}

// 2. Faire des appels authentifiés
async function getAlerts() {
  const token = localStorage.getItem('access_token');
  const response = await fetch(
    'http://localhost:8000/api/epidemic/alerts/active',
    {
      headers: {
        'Authorization': `Bearer ${token}`
      }
    }
  );
  return await response.json();
}

// 3. Refresher le token avant expiration
async function refreshToken() {
  const refreshToken = localStorage.getItem('refresh_token');
  const response = await fetch(
    'http://localhost:8000/api/bracelet/token/refresh',
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ refresh_token: refreshToken })
    }
  );
  
  const data = await response.json();
  localStorage.setItem('access_token', data.access_token);
  localStorage.setItem('token_expiry', Date.now() + data.expires_in * 1000);
  
  console.log('✅ Token refreshed');
  return data.access_token;
}

// 4. Vérifier le token
async function verifyToken() {
  const token = localStorage.getItem('access_token');
  const response = await fetch(
    'http://localhost:8000/api/bracelet/verify',
    {
      headers: { 'Authorization': `Bearer ${token}` }
    }
  );
  return await response.json();
}

// 5. Logout
async function logout() {
  const token = localStorage.getItem('access_token');
  await fetch(
    'http://localhost:8000/api/bracelet/logout',
    {
      method: 'POST',
      headers: { 'Authorization': `Bearer ${token}` }
    }
  );
  
  localStorage.removeItem('access_token');
  localStorage.removeItem('refresh_token');
  localStorage.removeItem('token_expiry');
  
  console.log('✅ Logged out');
}
```

---

## ⚙️ Configuration

Fichiers clés:
- `api/auth.py` - Génération/vérification tokens, blacklist
- `api/bracelet.py` - Endpoints scan, refresh, verify, logout
- `token_blacklist.json` - Tokens révoqués (persistance)
- `core/security.py` - Chiffrement AES (QR)

---

## 🔐 Sécurité

| Aspect | Niveau |
|--------|--------|
| **Signature** | HS256 (HMAC SHA-256) |
| **Clé secrète** | `SECRET_JWT` dans `api/auth.py` |
| **Access token** | 15 minutes (court-vivant) |
| **Refresh token** | 7 jours (long-vivant) |
| **Blacklist** | Persistance en fichier JSON |
| **Transport** | Recommandé: HTTPS |
| **Stockage frontend** | localStorage (attention XSS) |

---

## 📊 Cas d'Usage

### Cas 1: Token expiré → Refresh
```
Minute 0: Scan QR → access_token (expire à 15 min)
Minute 10: Refresh sans rescanner → nouveau access_token
Minute 25: Refresh → nouveau access_token
...
```

### Cas 2: Suspect compromise → Revoke
```
Token volé détecté
→ POST /logout avec le token
→ Token ajouté à blacklist
→ Toutes futures requêtes rejetées
```

### Cas 3: Session expiration
```
Refresh token expire (7 jours)
→ Frontend doit rescanner QR
→ Nouvelle session (nouvelle paire tokens)
```

---

## 🧪 Tester

```bash
# Lancer le serveur
python -m uvicorn main:app --reload

# Dans un autre terminal
python test_jwt_workflow.py
```

---

## 📝 Notes

1. **SECRET_JWT** - À changer en production (actuellement: `"CHANGE_ME_SECRET"`)
2. **Blacklist persistance** - Utilise JSON file (pour prod: DB Redis)
3. **Refresh token strategy** - Peut être amélioré avec rotation automatique
4. **Token storage** - localStorage est XSS-vulnerable (considérer httpOnly cookies)

