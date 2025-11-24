# 📱 Tester le Scan QR avec Votre Téléphone Portable

## ✅ Configuration Effectuée

- ✅ Mode démo **désactivé** - L'application demande maintenant le scan QR
- ✅ QR code de test généré : `qr_test_scannable.png`
- ✅ Contact ajouté à la base de données

## 🚀 Étapes pour Tester avec Votre Téléphone

### Étape 1 : Démarrer le Backend

**Terminal 1** :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**Vérifier** : Ouvrez `http://localhost:8000` - vous devriez voir la page d'accueil

### Étape 2 : Trouver l'IP de Votre Ordinateur

**Dans PowerShell** :

```powershell
ipconfig
```

Cherchez **"Adresse IPv4"** sous votre connexion WiFi (ex: `192.168.1.100` ou `192.168.0.100`)

**Note** : Votre téléphone et votre ordinateur doivent être sur le **même réseau WiFi**

### Étape 3 : Lancer Flutter Accessible sur le Réseau Local

**Terminal 2** :

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app

# Remplacer 192.168.1.100 par VOTRE IP réelle
flutter run -d chrome --web-hostname 0.0.0.0 --web-port 52653
```

**OU** pour que Flutter affiche toutes les URLs disponibles :

```powershell
flutter run -d chrome --web-hostname 0.0.0.0
```

Flutter affichera quelque chose comme :
```
Flutter run key commands.
...
• Web Server • http://192.168.1.100:52653/
• Web Server • http://localhost:52653/
```

### Étape 4 : Configurer l'URL de l'API pour le Téléphone

**Important** : Si vous testez depuis un téléphone, l'API doit être accessible depuis le téléphone.

**Option A : Modifier la configuration temporairement**

Dans `lib/config/app_config.dart`, changez temporairement :

```dart
Environment.local: Config(
  apiBaseUrl: 'http://192.168.1.100:8000', // Remplacez par VOTRE IP
  apiBaseUrlIOS: 'http://192.168.1.100:8000', // Remplacez par VOTRE IP
  ...
)
```

**Option B : Utiliser votre IP dans l'émulateur/simulateur**

- Pour Android Emulator : `10.0.2.2` → reste `10.0.2.2`
- Pour iOS Simulator : `127.0.0.1` → reste `127.0.0.1`
- Pour Web/Chrome sur téléphone : Utilisez l'IP de votre ordinateur (ex: `192.168.1.100:8000`)

### Étape 5 : Afficher le QR Code sur Votre Ordinateur

**Ouvrez le QR code** :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
start qr_test_scannable.png
```

Ou naviguez vers le dossier et double-cliquez sur `qr_test_scannable.png`

Le QR code s'affiche à l'écran de votre ordinateur.

### Étape 6 : Accéder à l'Application depuis Votre Téléphone

**Sur votre téléphone portable** :

1. **Connectez-vous au même WiFi** que votre ordinateur

2. **Ouvrez votre navigateur** (Chrome, Safari, etc.)

3. **Allez sur** : `http://192.168.1.100:52653/`
   - (Remplacez `192.168.1.100` par l'IP de VOTRE ordinateur)

4. **Autorisez la caméra** :
   - Chrome vous demandera la permission d'accéder à la caméra
   - Cliquez sur **"Autoriser"** ou **"Allow"**

5. **L'écran de scan QR apparaît** avec la caméra activée

### Étape 7 : Scanner le QR Code

1. **Pointez votre téléphone** vers le QR code affiché sur l'écran de l'ordinateur

2. **Maintenez stable** à environ 30-50 cm du QR code

3. **L'application détecte automatiquement** le QR code

4. **Les données sont envoyées** au backend automatiquement

5. **Vous êtes redirigé** vers le Dashboard après authentification

## 🎯 Résultat Attendu

Après le scan réussi :

✅ L'application détecte le QR code  
✅ Les données sont envoyées au backend  
✅ Vous recevez un token JWT  
✅ Vous êtes authentifié  
✅ Vous êtes redirigé vers le Dashboard  
✅ Vous pouvez naviguer dans l'application  

## 🔧 Configuration Alternative : Utiliser USB/Tethering

Si vous ne pouvez pas utiliser WiFi, vous pouvez :

### Option 1 : USB Debugging (Android)

1. **Connectez votre téléphone en USB**
2. **Activez le débogage USB** sur le téléphone
3. **Sur l'ordinateur** :
   ```powershell
   flutter devices
   flutter run
   ```
   Flutter détectera automatiquement votre téléphone et installera l'app

### Option 2 : Tethering WiFi

1. **Créez un point d'accès WiFi** depuis votre téléphone
2. **Connectez votre ordinateur** à ce réseau
3. **Suivez les étapes ci-dessus** en utilisant l'IP de l'ordinateur sur ce réseau

## 🐛 Dépannage

### L'application ne s'ouvre pas sur le téléphone

**Vérifier** :
1. ✅ Les deux appareils sont sur le même WiFi
2. ✅ L'IP est correcte (vérifiez avec `ipconfig`)
3. ✅ Le port n'est pas bloqué par le pare-feu Windows
4. ✅ Flutter affiche bien `--web-hostname 0.0.0.0`

**Tester la connexion** :
- Depuis le téléphone, ouvrez : `http://192.168.1.100:52653/` dans le navigateur
- Vous devriez voir l'application

### La caméra ne s'active pas

**Solution** :
1. Vérifiez les permissions dans le navigateur
2. Sur Chrome, cliquez sur l'icône de cadenas (🔒) dans la barre d'adresse
3. Autorisez l'accès à la caméra

### Le QR code n'est pas détecté

**Vérifier** :
1. ✅ Le QR code est bien visible (taille suffisante)
2. ✅ La lumière est suffisante
3. ✅ Pas de reflets sur l'écran
4. ✅ Le téléphone est stable et bien positionné

### Le backend ne reçoit pas la requête

**Vérifier** :
1. ✅ Le backend tourne sur `http://localhost:8000`
2. ✅ L'URL de l'API est correcte dans `app_config.dart`
3. ✅ Pour téléphone, utilisez l'IP de l'ordinateur : `http://192.168.1.100:8000`

**Tester l'API** :
- Depuis le téléphone, ouvrez : `http://192.168.1.100:8000` dans le navigateur
- Vous devriez voir la page d'accueil de l'API

### Erreur 404 : Contact non trouvé

**Solution** :
1. Vérifiez que le contact est dans `contacts_db.json` :
   ```powershell
   cd backend/api/Epidemiological-Detection-System-fastapi
   cat contacts_db.json | Select-String "TEST_001"
   ```
2. Si le contact n'existe pas, régénérez le QR code :
   ```powershell
   python generate_test_qr.py
   ```

## 📋 Checklist Avant de Tester

- [ ] Backend démarré sur `http://localhost:8000`
- [ ] IP de l'ordinateur trouvée avec `ipconfig`
- [ ] Flutter lancé avec `--web-hostname 0.0.0.0`
- [ ] Application accessible depuis le téléphone (`http://IP:52653/`)
- [ ] QR code `qr_test_scannable.png` ouvert sur l'ordinateur
- [ ] Téléphone et ordinateur sur le même WiFi
- [ ] Caméra autorisée dans le navigateur du téléphone
- [ ] Configuration API mise à jour avec l'IP de l'ordinateur

## 🎯 Quick Start Commands

```powershell
# Terminal 1 - Backend
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000

# Terminal 2 - Flutter
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter run -d chrome --web-hostname 0.0.0.0 --web-port 52653

# Terminal 3 - Ouvrir QR code
cd backend/api/Epidemiological-Detection-System-fastapi
start qr_test_scannable.png
```

**Puis sur votre téléphone** :
- Allez sur `http://VOTRE_IP:52653/`
- Scannez le QR code affiché sur l'ordinateur
- Testez ! 🚀

---

**Bon test ! Le scan QR fonctionne maintenant ! 📱✨**

