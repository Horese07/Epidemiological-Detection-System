# 🚀 Guide de Configuration pour les Tests Locaux

Ce guide vous explique comment configurer et tester l'application mobile en environnement local.

## 📋 Prérequis

- ✅ Flutter SDK 3.0+ (actuellement: Flutter 3.35.6)
- ✅ Dart SDK 2.17+
- ✅ Android Studio / Xcode (pour émulateurs/simulateurs)
- ✅ Python 3.8+ (pour le backend API)
- ✅ Git

## 🔧 Configuration de l'Application Mobile

### 1. Installation des dépendances

Les dépendances sont déjà installées. Si vous devez les réinstaller :

```bash
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter pub get
```

### 2. Génération du code

Le code a déjà été généré avec `build_runner`. Pour le régénérer si nécessaire :

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. Configuration de l'environnement

L'application utilise un système de configuration centralisé dans `lib/config/app_config.dart`.

**Pour les tests locaux**, l'environnement est déjà configuré sur `Environment.local` :

- **API URL Android Emulator** : `http://10.0.2.2:8000`
  - `10.0.2.2` est l'alias spécial pour `localhost` dans l'émulateur Android
  
- **API URL iOS Simulator** : `http://127.0.0.1:8000`

- **MQTT Broker** : `test.mosquitto.org` (broker public de test)
  - Port : `1883`
  - Secure : `false`

Pour changer d'environnement, modifiez la ligne suivante dans `lib/config/app_config.dart` :

```dart
static const Environment _environment = Environment.local; // ou Environment.production
```

### 4. Permissions Android

Les permissions ont déjà été ajoutées dans `android/app/src/main/AndroidManifest.xml` :

- ✅ Camera (pour le scan QR)
- ✅ Location (GPS pour la carte)
- ✅ Internet
- ✅ Notifications

## 🔧 Configuration du Backend API

### 1. Installation des dépendances Python

```bash
cd backend/api/Epidemiological-Detection-System-fastapi

# Créer un environnement virtuel (recommandé)
python -m venv venv

# Activer l'environnement virtuel
# Windows PowerShell:
.\venv\Scripts\Activate.ps1
# Windows CMD:
.\venv\Scripts\activate.bat
# Linux/Mac:
source venv/bin/activate

# Installer les dépendances
pip install -r requirements.txt
```

### 2. Générer les QR codes de test (optionnel)

Pour générer des QR codes de test pour l'authentification :

```bash
python generate_and_encrypt_qr.py
```

Cela génère :
- 25 QR codes PNG dans le dossier `qr_codes/`
- `contacts_db.json` avec les données de contacts
- `bracelets_export.csv` pour référence

### 3. Démarrer le serveur backend

```bash
# Dans le dossier backend/api/Epidemiological-Detection-System-fastapi
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Le serveur sera accessible sur :
- `http://localhost:8000` (depuis votre machine)
- `http://10.0.2.2:8000` (depuis l'émulateur Android)
- `http://127.0.0.1:8000` (depuis le simulateur iOS)

### 4. Vérifier que le serveur fonctionne

Ouvrez votre navigateur et allez sur :
- `http://localhost:8000` - Page d'accueil de l'API
- `http://localhost:8000/docs` - Documentation interactive Swagger

## 📱 Tester l'Application Mobile

### 1. Préparer l'émulateur/simulateur

**Android Emulator:**
- Ouvrez Android Studio
- Créez/lancez un émulateur Android (API 21+)
- Vérifiez que l'émulateur peut accéder à Internet

**iOS Simulator:**
- Ouvrez Xcode
- Créez/lancez un simulateur iOS

### 2. Vérifier la connectivité réseau

**Depuis l'émulateur Android:**
- `10.0.2.2` pointe automatiquement vers `localhost` de votre machine
- L'application est déjà configurée pour utiliser `http://10.0.2.2:8000`

**Depuis le simulateur iOS:**
- `127.0.0.1` ou `localhost` fonctionne directement
- L'application est déjà configurée pour utiliser `http://127.0.0.1:8000`

### 3. Lancer l'application

```bash
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app

# Lister les appareils disponibles
flutter devices

# Lancer sur un appareil spécifique
flutter run

# Ou lancer sur un appareil spécifique par son ID
flutter run -d <device_id>
```

### 4. Test du flux d'authentification

1. **Scanner un QR code** :
   - Utilisez un QR code généré dans `backend/api/Epidemiological-Detection-System-fastapi/qr_codes/`
   - Ou utilisez un scanner QR externe pour lire le contenu du QR code
   
2. **Vérifier la connexion API** :
   - L'application devrait se connecter à l'API backend
   - Vous verrez les logs dans la console Flutter

3. **Vérifier l'authentification** :
   - Après le scan, l'application devrait être authentifiée
   - Le tableau de bord devrait s'afficher

## 🐛 Dépannage

### Problème: "Connection refused" ou "Network error"

**Solution:**
1. Vérifiez que le backend tourne sur le port 8000
2. Pour Android Emulator, utilisez `10.0.2.2` au lieu de `localhost`
3. Pour iOS Simulator, utilisez `127.0.0.1`
4. Vérifiez que l'émulateur peut accéder à Internet

### Problème: Les permissions ne sont pas accordées

**Solution:**
1. Vérifiez que les permissions sont bien dans `AndroidManifest.xml`
2. Sur Android 6+, les permissions sont demandées à l'exécution
3. Accédez aux paramètres de l'app dans l'émulateur et accordez les permissions manuellement

### Problème: Le code généré n'est pas à jour

**Solution:**
```bash
flutter pub run build_runner clean
flutter pub run build_runner build --delete-conflicting-outputs
```

### Problème: Erreurs de build Android

**Solution:**
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

### Problème: Le backend ne répond pas

**Solution:**
1. Vérifiez que le backend tourne : `http://localhost:8000`
2. Vérifiez les logs du serveur pour voir les erreurs
3. Vérifiez que le port 8000 n'est pas utilisé par une autre application

## 📝 Notes Importantes

### URLs de Test

- **Backend API (Local)** : `http://10.0.2.2:8000` (Android Emulator) ou `http://127.0.0.1:8000` (iOS Simulator)
- **MQTT Broker (Test)** : `test.mosquitto.org:1883`

### Changement d'Environnement

Pour passer de l'environnement local à la production :

1. Modifiez `lib/config/app_config.dart`
2. Changez `Environment.local` en `Environment.production`
3. Relancez l'application

### Configuration du MQTT

Pour les tests locaux, le broker MQTT public `test.mosquitto.org` est utilisé. 
Pour la production, vous devrez configurer votre propre broker MQTT sécurisé.

## 🎯 Prochaines Étapes

1. ✅ Configuration terminée
2. ✅ Dépendances installées
3. ✅ Code généré
4. 🔄 Démarrer le backend : `uvicorn main:app --reload --host 0.0.0.0 --port 8000`
5. 🔄 Lancer l'application : `flutter run`
6. 🔄 Tester le scan QR et l'authentification

## 📚 Ressources

- [Documentation Flutter](https://docs.flutter.dev/)
- [Documentation FastAPI](https://fastapi.tiangolo.com/)
- [Documentation MQTT](https://mqtt.org/)
- README du projet : `mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app/README.md`

---

**Bon test ! 🚀**

