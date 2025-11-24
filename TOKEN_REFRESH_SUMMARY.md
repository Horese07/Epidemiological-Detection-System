# 🚀 Résumé: Token Refresh, Revocation & Blacklist

## ✅ Fichiers Créés/Modifiés

### **1. Services & API**
- ✅ `api/auth.py` - **Complètement refondu** avec:
  - `create_session_token()` - Génère access token (15 min)
  - `create_refresh_token()` - Génère refresh token (7 jours)
  - `verify_token()` - Vérifie + blacklist check
  - `revoke_token()` - Ajoute à la blacklist
  - `load_blacklist()` / `save_blacklist()` - Persistance

- ✅ `api/bracelet.py` - **3 nouveaux endpoints:**
  - `POST /api/bracelet/token/refresh` - Renouveler access token
  - `POST /api/bracelet/logout` - Révoquer token
  - `GET /api/bracelet/verify` - Vérifier token valide
  - **Endpoint scan amélioré** - Retourne access + refresh tokens

### **2. Documentation**
- ✅ `JWT_AUTHENTICATION.md` - Guide complet (endpoints, flux, sécurité)
- ✅ `test_jwt_workflow.py` - Test interactif du workflow complet

---

## 📊 Flux Complet

```
Frontend Scanner
       ↓
┌──────────────────────────────────────────────────┐
│ 1. Scan QR                                      │
│    GET /api/bracelet/scan?qr=...                │
└──────────────────────────────────────────────────┘
       ↓
┌──────────────────────────────────────────────────┐
│ Backend Déchiffre:                              │
│ - AES Decrypt(qr) → JSON payload                │
│ - Vérifie from_hash en DB                       │
│ - Génère 2 tokens:                              │
│   • access_token (15 min)                       │
│   • refresh_token (7 jours)                     │
└──────────────────────────────────────────────────┘
       ↓
┌──────────────────────────────────────────────────┐
│ Frontend Stocke:                                │
│ localStorage['access_token'] = ...              │
│ localStorage['refresh_token'] = ...             │
└──────────────────────────────────────────────────┘
       ↓
       ├─ Appels authentifiés (+ Authorization header)
       │  GET /api/epidemic/alerts/active
       │  Header: Authorization: Bearer <access_token>
       │
       ├─ Vérifier token (optionnel)
       │  GET /api/bracelet/verify
       │  → {"valid": true, ...}
       │
       └─ Token expire après 15 min
          POST /api/bracelet/token/refresh
          {"refresh_token": "..."}
          → nouveau access_token
          → stocke en localStorage
          → Continue appels authentifiés...
       
       Après 7 jours (refresh expire)
       → Frontend rescanne QR
       → Nouvelle paire de tokens
```

---

## 🔑 3 Fonctionnalités Clés

### **1️⃣ Token Refresh (sans rescanner)**
```bash
curl -X POST http://localhost:8000/api/bracelet/token/refresh \
  -H "Content-Type: application/json" \
  -d '{"refresh_token": "eyJhbGciOiJIUzI1NiIs..."}'

# Réponse:
{
  "access_token": "eyJhbGciOiJIUzI1NiIs...",
  "token_type": "Bearer",
  "expires_in": 900
}
```

### **2️⃣ Token Verification**
```bash
curl http://localhost:8000/api/bracelet/verify \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIs..."

# Réponse (valide):
{
  "valid": true,
  "bracelet_id": "60f335...",
  "contact_id": "79",
  "expires_at": "2025-11-21T12:45:45.123456"
}

# Réponse (blacklisted/expiré):
{
  "valid": false,
  "message": "Token has been revoked"
}
```

### **3️⃣ Token Revocation (Logout)**
```bash
curl -X POST http://localhost:8000/api/bracelet/logout \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIs..."

# Réponse:
{
  "success": true,
  "message": "Logged out successfully. Token revoked.",
  "revoked_token": "eyJhbGciOiJIUzI1Ni..."
}

# Après logout, le token est dans token_blacklist.json
# → Toute tentative de réutilisation échouera
```

---

## 🔐 Tokens JWT (Contenu)

### **Access Token (15 min)**
```json
{
  "sub": "60f335...",              ← bracelet_id
  "contact_id": "79",
  "iat": 1732208400,               ← issued at
  "exp": 1732209300                ← expires (15 min)
}
```

### **Refresh Token (7 jours)**
```json
{
  "sub": "60f335...",
  "contact_id": "79",
  "type": "refresh",               ← type identifier
  "iat": 1732208400,
  "exp": 1732813200                ← expires (7 jours)
}
```

---

## 📁 Blacklist Persistance

**Fichier:** `token_blacklist.json`

```json
[
  "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  ...
]
```

**Workflow:**
1. ✅ User appelle `POST /logout`
2. ✅ Token vérifié (valide et non blacklisted)
3. ✅ Token ajouté à la liste
4. ✅ Fichier sauvegardé sur disque
5. ❌ Futures requêtes avec ce token → "Token has been revoked"

---

## 🧪 Tester le Workflow

```bash
# Terminal 1: Lancer le serveur
uvicorn main:app --reload

# Terminal 2: Lancer le test
python test_jwt_workflow.py

# Le test va:
# 1. Scanner QR → obtenir tokens
# 2. Vérifier token (valide)
# 3. Refresh token → nouveau access_token
# 4. Vérifier nouveau token (valide)
# 5. Logout → révoquer
# 6. Vérifier après logout → invalide (blacklisted)
```

---

## 📋 Checklist de Sécurité

- ✅ Tokens signés avec `SECRET_JWT` (HS256)
- ✅ Access token court-vivant (15 min)
- ✅ Refresh token long-vivant (7 jours)
- ✅ Blacklist persistante (JSON file)
- ✅ Vérification automatique de blacklist
- ✅ Extraction token du header Authorization
- ⚠️ **À faire en production:**
  - Changer `SECRET_JWT` en variable d'environnement
  - Remplacer blacklist JSON par Redis DB
  - Utiliser HTTPS (TLS/SSL)
  - Stocker tokens en httpOnly cookies (au lieu localStorage)
  - Ajouter CSRF protection

---

## 🎯 Cas d'Usage

### Workflow Normal
```
1. Scan QR → access_token (15 min)
2. Appels API protégés (10 min)
3. Token expire → Refresh
4. Nouveau access_token (15 min)
5. Continue appels (5 min)
6. Logout → Blacklist token
```

### Token Volé
```
1. Détection de compromission
2. POST /logout avec token volé
3. Token ajouté à blacklist
4. Attaquant ne peut plus utiliser
5. User rescanne QR → nouvelle session
```

### Session Expiration
```
1. Refresh token expire (7 jours)
2. Frontend essaie refresh → FAIL
3. Frontend rescanne QR
4. Nouvelle paire de tokens
5. Nouvelle session démarre
```

---

## 📚 Fichiers à Consulter

| Fichier | Contenu |
|---------|---------|
| `api/auth.py` | Logique tokens + blacklist |
| `api/bracelet.py` | Endpoints (scan, refresh, logout, verify) |
| `JWT_AUTHENTICATION.md` | Documentation complète |
| `test_jwt_workflow.py` | Test interactif |
| `token_blacklist.json` | Tokens révoqués (généré) |

---

## 🚀 Prochaines Étapes (Optionnel)

1. **Stocker blacklist en Redis** - Meilleure performance
2. **Token rotation** - Refresh crée nouveau refresh_token aussi
3. **Device tracking** - Lier tokens à device_id
4. **Rate limiting** - Limiter refresh attempts
5. **Audit logging** - Enregistrer scan/logout/refresh

