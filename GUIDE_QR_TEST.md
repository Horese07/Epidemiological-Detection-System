# 📱 Guide : Utiliser le QR Code de Test

## ✅ QR Code Généré avec Succès !

Un QR code de test a été généré et est prêt à être scanné.

## 📁 Localisation du Fichier

**Fichier QR Code** : `qr_test_scannable.png`  
**Emplacement** : `backend/api/Epidemiological-Detection-System-fastapi/qr_test_scannable.png`

## 🎯 Comment Utiliser le QR Code

### Étape 1 : Ouvrir le QR Code sur votre Ordinateur

1. Naviguez vers : `backend/api/Epidemiological-Detection-System-fastapi/`
2. Ouvrez le fichier : `qr_test_scannable.png`
3. Le QR code sera affiché à l'écran

### Étape 2 : Scanner avec votre Téléphone

**Option A : Scanner avec l'application mobile Flutter**
1. Lancez votre application Flutter
2. Arrivez sur l'écran de scan QR
3. Pointz la caméra vers le QR code affiché sur votre ordinateur
4. L'application devrait scanner et envoyer les données au backend

**Option B : Scanner avec une application QR externe (pour tester)**
1. Utilisez n'importe quelle application de scan QR sur votre téléphone
2. Scannez le QR code
3. Le contenu scanné sera au format : `base64iv:base64encryptedpayload`
4. Vous pouvez copier ce contenu pour tester directement avec l'API

### Étape 3 : Vérifier que le Backend Fonctionne

Assurez-vous que le backend est démarré :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### Étape 4 : Tester avec l'API

Une fois le QR code scanné, l'application devrait automatiquement appeler :

```
GET http://localhost:8000/api/bracelet/scan?qr=<contenu_chiffré_scanné>
```

**Réponse attendue** :
```json
{
  "auth": "success",
  "contact_data": {
    "contact_id": "TEST_001",
    "from_hash": "testuser1234567890123456789012345678901234567890123456789012345678",
    "to_hash": "testcontact1234567890123456789012345678901234567890123456789012345678",
    "distance_meters": "1.85",
    "pos_id": "ZONE_001",
    "detected_at": "2025-11-21 21:55:14.251435"
  },
  "session_token": "eyJhbGciOiJIUzI1NiIs...",
  "refresh_token": "eyJhbGciOiJIUzI1NiIs...",
  "token_type": "Bearer",
  "expires_in": 900,
  "refresh_expires_in": 604800
}
```

## 📋 Informations du QR Code de Test

- **Contact ID** : `TEST_001`
- **From Hash** : `testuser1234567890123456789012345678901234567890123456789012345678`
- **Distance** : `1.85 mètres`
- **Zone** : `ZONE_001`

## 🔄 Générer un Nouveau QR Code

Si vous voulez générer un nouveau QR code de test :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python generate_test_qr.py
```

Cela créera un nouveau fichier `qr_test_scannable.png` avec des données actualisées.

## 🔍 Dépannage

### Le scan ne fonctionne pas

1. **Vérifier que le backend est démarré** :
   - Ouvrez : `http://localhost:8000`
   - Vous devriez voir la page d'accueil de l'API

2. **Vérifier que le contact est dans la base de données** :
   - Le script a automatiquement ajouté le contact à `contacts_db.json`
   - Vérifiez que le fichier contient un contact avec `from_hash` = `testuser123...`

3. **Vérifier la qualité du QR code** :
   - Assurez-vous que le QR code est bien visible
   - La lumière doit être suffisante
   - Le QR code ne doit pas être flou

### L'application ne détecte pas le QR code

1. **Vérifier les permissions caméra** :
   - L'application doit avoir la permission d'accéder à la caméra
   - Sur Android, allez dans Paramètres > Applications > [Votre app] > Permissions

2. **Vérifier que la caméra fonctionne** :
   - Testez avec une autre application pour vérifier que la caméra fonctionne

3. **Vérifier les logs Flutter** :
   - Regardez les logs dans le terminal où vous avez lancé `flutter run`
   - Vous devriez voir des messages comme :
     - `✔ Step A — Scan QR using Flutter`
     - `📱 Raw QR scanned...`

### Le backend ne reconnaît pas le QR code

1. **Vérifier le format du QR code** :
   - Le contenu doit être au format : `base64iv:base64encryptedpayload`
   - Il doit contenir deux parties séparées par `:`

2. **Vérifier les logs du backend** :
   - Regardez les logs dans le terminal où vous avez lancé `uvicorn`
   - Vous devriez voir les erreurs s'il y en a

## 📱 Afficher le QR Code

**Option 1 : Depuis l'explorateur de fichiers**
1. Naviguez vers : `backend/api/Epidemiological-Detection-System-fastapi/`
2. Double-cliquez sur `qr_test_scannable.png`
3. Il s'ouvrira dans votre visionneuse d'images

**Option 2 : Depuis le terminal (si vous avez une commande)**
```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
start qr_test_scannable.png
```

**Option 3 : Copier le chemin complet**
```
C:\Users\houcine\Desktop\Bureau\Projets\Epidemiological-surveillance-system\backend\api\Epidemiological-Detection-System-fastapi\qr_test_scannable.png
```

## ✅ Checklist de Test

- [ ] Backend démarré sur `http://localhost:8000`
- [ ] QR code affiché sur l'écran de l'ordinateur
- [ ] Application Flutter lancée
- [ ] Écran de scan QR ouvert
- [ ] Caméra pointée vers le QR code
- [ ] QR code détecté par l'application
- [ ] Données envoyées au backend
- [ ] Réponse reçue du backend
- [ ] Navigation vers le Dashboard réussie

---

**Bon test ! 🚀**

Le QR code est prêt à être utilisé. Ouvrez simplement le fichier `qr_test_scannable.png` et scannez-le avec votre téléphone !

