# API Routes — Epidemiological Detection System

Ce document liste les routes actuelles du projet ainsi que des routes recommandées pour compléter l'API. Il inclut la méthode HTTP, le chemin, une description courte, les paramètres attendus et des exemples de réponse.

---

## Routes existantes

- **GET /api/bracelet/scan?qr=...**
  - Description : point d'entrée public pour scanner un QR chiffré.
  - Paramètres : query `qr` (string) — contenu chiffré du QR (format `iv:ct` pour AES-CBC ou `iv:ct:tag` pour AES-GCM).
  - Logique : déchiffre le payload, extrait `bracelet_id`, vérifie l'existence en base, génère un token de session (JWT) et retourne les données utilisateur.
  - Auth : aucune (utilisé par lecteurs/terminaux physiques).
  - Réponse (succès) :
    ```json
    {
      "auth": "success",
      "session_token": "<jwt>",
      "user_data": { /* données du bracelet/utilisateur */ }
    }
    ```
  - Codes d'erreur : 400 (QR invalide), 404 (bracelet non trouvé).

- **GET /api/user/me**
  - Description : endpoint protégé retournant les informations du bracelet/utilisateur liées au token.
  - Header : `Authorization: Bearer <jwt>`
  - Logique : dépendance `get_current_user` valide le JWT et expose `bracelet_id` au handler.
  - Auth : requise (JWT).
  - Réponse : objet JSON avec les données retournées par `get_bracelet_data(bracelet_id)`.

---

## Routes recommandées (à implémenter)

- **POST /api/bracelet/register** (admin/service)
  - Description : créer/enregistrer un bracelet, générer `token_public` (8 chars), `bracelet_hash` et QR chiffré.
  - Entrée : JSON { "name": "Nom", "group_name": "Classe A", ... }
  - Sortie : { "bracelet_hash": "...", "token_public": "...", "qr_encrypted": "iv:ct[:tag]" }
  - Notes : restreindre cette route (RBAC). Le QR retourné peut être l'image PNG (content-type image/png) ou le texte chiffré.

- **POST /api/bracelet/revoke** (admin)
  - Description : marquer un bracelet comme révoqué (`is_revoked = true`).
  - Entrée : JSON { "bracelet_hash": "..." }
  - Sortie : 200 OK / statut.

- **GET /api/bracelet/{bracelet_hash}** (admin/service)
  - Description : récupérer métadonnées d'un bracelet.
  - Auth : restreint.

- **POST /api/sensors/push** (device)
  - Description : endpoint pour que les appareils/bracelets envoient leurs mesures (température, rythme cardiaque, RSSI, etc.).
  - Entrée : JSON { "bracelet_hash":"...", "timestamp":"...", "metrics": { "temp":36.7, ... } }
  - Auth : clé API ou certificat, selon l'architecture.

- **GET /api/alerts**
  - Description : liste des alertes détectées.
  - Auth : utilisateur/admin selon le rôle.

- **POST /api/alerts/{alert_id}/ack**
  - Description : acquitter une alerte.

---

## Routes pour distribution et accès aux QR (optionnel)

- **GET /qr/{bracelet_hash}.png**
  - Description : sert l'image QR chiffrée (si vous voulez un URL pour télécharger le QR).
  - Auth : fortement recommandé de restreindre l'accès (signed URLs ou accès interne).

---

## Sécurité & recommandations

- Toujours utiliser HTTPS (TLS) pour toutes les routes.
- Utiliser AES-GCM (authentifié) pour les payloads QR si possible — cela protège l'intégrité en plus de la confidentialité.
- Ne jamais hard-coder les secrets (`SECRET_JWT`, `AES_SECRET_KEY`) — utiliser des variables d'environnement ou un secret manager.
- JWT : courte durée d'expiration, rotation et révocation si nécessaire (blacklist).
- Restreindre les routes sensibles (`register`, `revoke`, `qr` accès) via RBAC.
- Logger/auditer les créations et révocations de bracelets.

---

## Exemples rapides

- Exemple payload chiffré (CBC) attendu dans la query `qr` :
  - `iv_b64:ct_b64`

- Exemple payload chiffré (GCM) :
  - `iv_b64:ct_b64:tag_b64`

- Exemple de réponse de `/api/bracelet/scan` (succès):
  ```json
  {
    "auth": "success",
    "session_token": "eyJhbGciOi...",
    "user_data": { "user":"Asmae", "temp":36.8 }
  }
  ```

---

Si tu veux, je peux convertir ce document en une spec OpenAPI minimale (FastAPI génère déjà la doc Swagger si les routes sont implémentées). Veux-tu que j'ajoute ce fichier au repo (commit) maintenant ?
