# 📱 Guide : Scanner le QR Code avec Votre Téléphone

## ✅ Préparation

Le QR code de test a été généré et est prêt à être scanné !

## 📋 Étapes pour Tester

### Étape 1 : Démarrer le Backend

**Ouvrez un terminal PowerShell** :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**Vérifiez que le backend fonctionne** :
- Ouvrez `http://localhost:8000` dans votre navigateur
- Vous devriez voir la page d'accueil de l'API

### Étape 2 : Démarrer l'Application Flutter

**Ouvrez un NOUVEAU terminal PowerShell** :

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter run -d chrome
```

L'application va s'ouvrir dans Chrome.

### Étape 3 : Afficher le QR Code sur Votre Ordinateur

1. **Ouvrez le fichier QR code** :
   - Naviguez vers : `backend/api/Epidemiological-Detection-System-fastapi/`
   - Double-cliquez sur : `qr_test_scannable.png`
   - Ou ouvrez directement : 
     ```powershell
     cd backend/api/Epidemiological-Detection-System-fastapi
     start qr_test_scannable.png
     ```

2. **Le QR code s'affiche dans votre visionneuse d'images**

### Étape 4 : Scanner avec Votre Téléphone Portable

**Option A : Scanner avec l'Application Flutter (Recommandé)**

1. **Sur votre téléphone portable** :
   - Ouvrez votre navigateur web
   - Allez sur : `http://localhost:52653/` (ou l'URL affichée dans Flutter)
   - Ou si votre téléphone est sur le même réseau WiFi :
     - Trouvez l'IP locale de votre ordinateur (ex: `192.168.1.100`)
     - Allez sur : `http://192.168.1.100:52653/`

2. **L'application s'ouvre et affiche l'écran de scan QR**

3. **Pointez la caméra vers le QR code** :
   - Placez votre téléphone devant le QR code affiché sur l'écran de l'ordinateur
   - La caméra devrait détecter automatiquement le QR code
   - L'application va scanner et envoyer les données au backend

**Option B : Scanner avec une Application QR Externe (Pour voir le contenu)**

1. Utilisez une application de scan QR sur votre téléphone
2. Scannez le QR code
3. Vous verrez le contenu chiffré : `base64iv:base64encryptedpayload`
4. Ce contenu sera automatiquement envoyé au backend par l'application Flutter

## 🎯 Configuration Réseau pour Téléphone

### Si votre téléphone est sur le même WiFi

L'application Flutter doit être accessible depuis votre téléphone :

1. **Trouver l'IP de votre ordinateur** :
   ```powershell
   ipconfig
   ```
   Cherchez "Adresse IPv4" sous votre connexion WiFi (ex: `192.168.1.100`)

2. **Lancer Flutter avec l'IP accessible** :
   ```powershell
   flutter run -d chrome --web-hostname 0.0.0.0 --web-port 52653
   ```

3. **Sur votre téléphone** :
   - Allez sur : `http://192.168.1.100:52653/`
   - (Remplacez par votre IP réelle)

### Si vous utilisez USB/Tethering

1. Connectez votre téléphone en USB
2. Activez le débogage USB
3. Flutter devrait détecter votre téléphone automatiquement :
   ```powershell
   flutter devices
   flutter run
   ```

## 🔧 Configuration de l'API pour le Téléphone

Si votre téléphone n'est pas sur le même réseau que l'ordinateur, vous devez :

1. **Configurer l'URL de l'API** dans `lib/config/app_config.dart` :
   - Remplacer `http://10.0.2.2:8000` (pour émulateur) par `http://192.168.1.100:8000` (IP de votre ordinateur)
   - Ou utiliser l'IP réelle de votre ordinateur sur le réseau local

2. **Vérifier que le backend est accessible** :
   - Depuis votre téléphone, ouvrez : `http://192.168.1.100:8000` dans le navigateur
   - Vous devriez voir la page d'accueil de l'API

## 📱 Résultat Attendu

Après avoir scanné le QR code avec succès :

1. ✅ L'application détecte le QR code
2. ✅ Les données sont envoyées au backend : `http://localhost:8000/api/bracelet/scan?qr=<encrypted>`
3. ✅ Le backend déchiffre et vérifie les données
4. ✅ Vous recevez une réponse avec :
   - `auth: "success"`
   - `session_token` (JWT)
   - `contact_data` avec les informations du contact
5. ✅ Vous êtes redirigé vers le Dashboard
6. ✅ Vous pouvez naviguer dans l'application

## 🐛 Dépannage

### L'application ne détecte pas le QR code

1. **Vérifier les permissions caméra** :
   - L'application doit avoir la permission d'accéder à la caméra
   - Sur Chrome Web, cliquez sur l'icône de cadenas dans la barre d'adresse > Autoriser la caméra

2. **Vérifier la qualité du QR code** :
   - Le QR code doit être bien visible
   - L'éclairage doit être suffisant
   - Évitez les reflets sur l'écran

3. **Vérifier que la caméra fonctionne** :
   - Testez avec une autre application pour vérifier que la caméra fonctionne

### Le backend ne reçoit pas la requête

1. **Vérifier que le backend tourne** :
   - Ouvrez `http://localhost:8000` sur votre ordinateur

2. **Vérifier les logs du backend** :
   - Vous devriez voir les requêtes dans le terminal où tourne uvicorn

3. **Vérifier l'URL de l'API** :
   - L'application doit pointer vers `http://localhost:8000` pour Chrome Web
   - Ou vers l'IP de votre ordinateur si vous testez depuis un téléphone

### Erreur 404 ou Contact non trouvé

1. **Vérifier que le contact est dans la base** :
   - Le script `generate_test_qr.py` a ajouté le contact à `contacts_db.json`
   - Vérifiez que le fichier existe et contient le contact avec `from_hash` = `testuser123...`

2. **Vérifier le format du QR code** :
   - Le contenu doit être au format : `base64iv:base64encryptedpayload`
   - Il doit contenir deux parties séparées par `:`

## 📋 Checklist de Test

Avant de scanner :

- [ ] Backend démarré sur `http://localhost:8000`
- [ ] Application Flutter lancée (accessible sur `http://localhost:52653/`)
- [ ] Écran de scan QR visible dans l'application
- [ ] QR code `qr_test_scannable.png` ouvert sur l'ordinateur
- [ ] Téléphone portable prêt avec l'application ouverte
- [ ] Caméra autorisée dans le navigateur
- [ ] Connexion au même réseau WiFi (si nécessaire)

## 🎯 Positionnement Optimal

Pour un scan réussi :

1. **Placez le QR code** :
   - Sur l'écran de votre ordinateur, bien visible
   - Taille suffisante (au moins 10x10 cm)
   - Bon éclairage, sans reflets

2. **Positionnez votre téléphone** :
   - À environ 30-50 cm du QR code
   - Caméra bien alignée et en face du QR code
   - Évitez les angles

3. **Stabilisez** :
   - Maintenez le téléphone stable
   - Laissez l'application détecter automatiquement

---

**Bon test ! Le QR code est prêt à être scanné ! 📱✨**

