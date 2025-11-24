# ✅ Résumé de la Configuration pour les Tests Locaux

## 🎯 Configuration Complétée

### 1. ✅ Permissions Android
Les permissions nécessaires ont été ajoutées dans `android/app/src/main/AndroidManifest.xml` :
- ✅ Camera (scan QR)
- ✅ Location (GPS)
- ✅ Internet
- ✅ Notifications

### 2. ✅ Configuration de l'API
- ✅ Fichier de configuration créé : `lib/config/app_config.dart`
- ✅ Configuration pour l'environnement local (localhost)
- ✅ URL API configurée pour Android Emulator : `http://10.0.2.2:8000`
- ✅ URL API configurée pour iOS Simulator : `http://127.0.0.1:8000`

### 3. ✅ Services Configurés
- ✅ `api_service.dart` mis à jour pour utiliser `AppConfig`
- ✅ `mqtt_service.dart` mis à jour pour utiliser `AppConfig`
- ✅ MQTT broker configuré pour les tests : `test.mosquitto.org:1883`

### 4. ✅ Dépendances Installées
- ✅ Flutter : Version 3.35.6 installée
- ✅ Dépendances Flutter installées avec `flutter pub get`
- ✅ Code généré avec `build_runner` (retrofit, json_serializable)

### 5. ✅ Documentation
- ✅ Guide complet créé : `SETUP_LOCAL.md`
- ✅ Script PowerShell pour démarrer le backend : `start_backend.ps1`

## 🚀 Prochaines Étapes pour Tester

### Étape 1: Démarrer le Backend API

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\start_backend.ps1
```

Ou manuellement :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi

# Créer/activer l'environnement virtuel
python -m venv venv
.\venv\Scripts\Activate.ps1

# Installer les dépendances (si pas déjà fait)
pip install -r requirements.txt

# Démarrer le serveur
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Le serveur sera accessible sur :
- `http://localhost:8000` (depuis votre machine)
- `http://10.0.2.2:8000` (depuis l'émulateur Android)
- `http://127.0.0.1:8000` (depuis le simulateur iOS)

### Étape 2: Générer les QR Codes de Test (Optionnel)

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
python generate_and_encrypt_qr.py
```

Cela génère des QR codes dans le dossier `qr_codes/` que vous pouvez scanner avec l'application.

### Étape 3: Lancer l'Application Mobile

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app

# Lister les appareils disponibles
flutter devices

# Lancer l'application
flutter run

# Ou sur un appareil spécifique
flutter run -d <device_id>
```

### Étape 4: Tester l'Application

1. **Vérifier la connexion API** : L'application devrait se connecter au backend
2. **Scanner un QR code** : Utilisez un QR code généré ou un scanner externe
3. **Tester l'authentification** : L'application devrait s'authentifier après le scan
4. **Vérifier le tableau de bord** : Le tableau de bord devrait s'afficher après authentification

## 🔧 Changement d'Environnement

Pour passer de l'environnement local à la production :

1. Ouvrez `lib/config/app_config.dart`
2. Changez `Environment.local` en `Environment.production`
3. Relancez l'application

## 📝 Configuration Actuelle

### Environnement Local (Actuel)
- **API URL (Android)** : `http://10.0.2.2:8000`
- **API URL (iOS)** : `http://127.0.0.1:8000`
- **MQTT Broker** : `test.mosquitto.org:1883` (non sécurisé, pour tests)

### Environnement Production (Prêt à être activé)
- **API URL** : `http://10.102.1.254:8080`
- **MQTT Broker** : `mqtt.example.com:8883` (sécurisé)

## 🐛 Dépannage Rapide

### Le backend ne démarre pas
```powershell
# Vérifier que Python est installé
python --version

# Vérifier que le port 8000 est libre
netstat -ano | findstr :8000
```

### L'application ne se connecte pas au backend
1. Vérifiez que le backend tourne sur le port 8000
2. Pour Android Emulator, utilisez `10.0.2.2` (déjà configuré)
3. Pour iOS Simulator, utilisez `127.0.0.1` (déjà configuré)
4. Vérifiez les logs dans la console Flutter

### Erreurs de permissions
1. Sur Android, les permissions sont demandées à l'exécution
2. Vérifiez dans les paramètres de l'app si les permissions sont accordées
3. Les permissions sont déjà dans `AndroidManifest.xml`

### Le code généré n'est pas à jour
```powershell
flutter pub run build_runner clean
flutter pub run build_runner build --delete-conflicting-outputs
```

## 📚 Documentation

- **Guide complet** : `SETUP_LOCAL.md`
- **README de l'app** : `README.md`
- **Documentation du backend** : `backend/api/Epidemiological-Detection-System-fastapi/README.md`

## ✅ Checklist Finale

- ✅ Permissions Android configurées
- ✅ Configuration d'environnement créée
- ✅ Services mis à jour
- ✅ Dépendances installées
- ✅ Code généré avec build_runner
- ✅ Documentation créée
- ✅ Script de démarrage du backend créé

## 🎉 Tout est Prêt !

Vous pouvez maintenant démarrer le backend et lancer l'application pour les tests locaux.

**Bon développement ! 🚀**

