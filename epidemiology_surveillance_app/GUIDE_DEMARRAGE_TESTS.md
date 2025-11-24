# 🚀 Guide Rapide : Comment Démarrer les Tests

## 📋 Table des Matières

1. [Tests de l'Application Mobile Flutter](#1-tests-de-lapplication-mobile-flutter)
2. [Tests avec Backend API](#2-tests-avec-backend-api)
3. [Tests Unitaires et Widgets](#3-tests-unitaires-et-widgets)
4. [Test Manuel de l'Application](#4-test-manuel-de-lapplication)

---

## 1. Tests de l'Application Mobile Flutter

### Option A : Test Rapide (Sans Backend - Mode Mock)

Si vous voulez tester rapidement l'interface sans démarrer le backend :

```powershell
# 1. Naviguer vers le dossier de l'application
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app

# 2. Vérifier les appareils disponibles
flutter devices

# 3. Lancer l'application (elle utilisera les données mock si le backend n'est pas disponible)
flutter run
```

L'application utilisera le `MockServer` pour les données si le backend n'est pas accessible.

### Option B : Test Complet (Avec Backend API)

Pour tester avec le vrai backend API :

#### Étape 1 : Démarrer le Backend API

**Option 1 : Utiliser le script PowerShell (Recommandé)**

```powershell
# Naviguer vers le dossier backend
cd backend/api/Epidemiological-Detection-System-fastapi

# Exécuter le script de démarrage
.\start_backend.ps1
```

**Option 2 : Démarrer manuellement**

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi

# Créer/activer l'environnement virtuel Python
python -m venv venv
.\venv\Scripts\Activate.ps1

# Installer les dépendances (si pas déjà fait)
pip install -r requirements.txt

# Démarrer le serveur
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

✅ **Vérifier que le backend fonctionne** :
- Ouvrez votre navigateur : `http://localhost:8000`
- Documentation API : `http://localhost:8000/docs`

#### Étape 2 : (Optionnel) Générer des QR Codes de Test

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi

# Activer l'environnement virtuel si pas déjà fait
.\venv\Scripts\Activate.ps1

# Générer les QR codes
python generate_and_encrypt_qr.py
```

Cela créera des QR codes dans `qr_codes/` que vous pourrez scanner avec l'application.

#### Étape 3 : Lancer l'Application Mobile

**Ouvrez un NOUVEAU terminal PowerShell** (gardez le backend en cours d'exécution) :

```powershell
# Naviguer vers le dossier de l'application
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app

# Lister les appareils disponibles
flutter devices

# Lancer l'application
flutter run

# Ou lancer sur un appareil spécifique
flutter run -d <device_id>
```

#### Étape 4 : Vérifier la Connectivité

Une fois l'application lancée, vérifiez dans les logs de Flutter :
- ✅ `🔧 Configuration actuelle:` - La configuration doit être affichée
- ✅ `🌐 API Base URL: http://10.0.2.2:8000` (pour Android Emulator)
- ✅ L'application devrait se connecter au backend

---

## 2. Tests avec Backend API

### Test de l'API Backend

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi

# Activer l'environnement virtuel
.\venv\Scripts\Activate.ps1

# Tester le workflow QR
python test_qr_workflow.py

# Tester le système d'alerte
python test_alert_simple.py

# Tester l'authentification JWT
python test_jwt_workflow.py

# Tester le système épidémique complet
python test_epidemic_system.py
```

---

## 3. Tests Unitaires et Widgets

### Exécuter les Tests Flutter

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app

# Tous les tests
flutter test

# Un fichier spécifique
flutter test test/widget_test.dart

# Tests avec couverture
flutter test --coverage
```

### Structure des Tests

Les tests sont dans le dossier `test/` :
- `test/widget_test.dart` - Tests de widgets

**Note** : Le fichier `widget_test.dart` actuel est un exemple. Vous pouvez le modifier pour tester vos widgets.

---

## 4. Test Manuel de l'Application

### Checklist de Test

Une fois l'application lancée, testez les fonctionnalités suivantes :

#### ✅ 1. Écran de Scan QR
- [ ] L'application démarre sur l'écran de scan QR
- [ ] La caméra s'ouvre correctement
- [ ] Les permissions sont demandées si nécessaire
- [ ] Vous pouvez scanner un QR code

#### ✅ 2. Authentification
- [ ] Après le scan d'un QR valide, l'application s'authentifie
- [ ] Le tableau de bord s'affiche
- [ ] Les données utilisateur sont chargées

#### ✅ 3. Tableau de Bord
- [ ] Les données environnementales s'affichent
- [ ] La qualité de l'air est visible
- [ ] La température et l'humidité sont affichées
- [ ] Le niveau de foule est affiché

#### ✅ 4. Alertes
- [ ] Les alertes récentes sont visibles
- [ ] Vous pouvez voir les détails d'une alerte
- [ ] Les notifications fonctionnent

#### ✅ 5. Carte des Services de Santé
- [ ] La carte s'affiche avec la localisation
- [ ] Les services de santé sont affichés
- [ ] Vous pouvez cliquer sur un service pour voir les détails
- [ ] La navigation vers le service fonctionne

#### ✅ 6. Qualité de l'Air
- [ ] Les données de qualité d'air sont affichées
- [ ] Les graphiques/tendances sont visibles

#### ✅ 7. Paramètres
- [ ] Les paramètres sont accessibles
- [ ] Vous pouvez modifier les préférences
- [ ] La déconnexion fonctionne

---

## 🔧 Commandes Rapides

### Démarrer Tout en Une Commande

**Terminal 1 - Backend :**
```powershell
cd backend/api/Epidemiological-Detection-System-fastapi; .\start_backend.ps1
```

**Terminal 2 - Application Mobile :**
```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app; flutter run
```

### Vérifier l'État

```powershell
# Vérifier que Flutter est installé
flutter doctor

# Vérifier les appareils disponibles
flutter devices

# Vérifier la version de Python
python --version

# Vérifier que le port 8000 est libre
netstat -ano | findstr :8000
```

---

## 🐛 Résolution de Problèmes

### Le backend ne démarre pas

1. **Vérifier Python** :
   ```powershell
   python --version
   ```

2. **Vérifier que le port 8000 est libre** :
   ```powershell
   netstat -ano | findstr :8000
   ```
   Si le port est utilisé, changez le port dans `start_backend.ps1` et dans `lib/config/app_config.dart`

3. **Vérifier les dépendances** :
   ```powershell
   cd backend/api/Epidemiological-Detection-System-fastapi
   .\venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```

### L'application ne se connecte pas au backend

1. **Vérifier que le backend tourne** : Ouvrez `http://localhost:8000`

2. **Vérifier la configuration** :
   - Android Emulator doit utiliser `http://10.0.2.2:8000`
   - iOS Simulator doit utiliser `http://127.0.0.1:8000`
   - Vérifiez dans `lib/config/app_config.dart` que l'environnement est `Environment.local`

3. **Vérifier les logs Flutter** : Les logs affichent l'URL de l'API utilisée

### L'émulateur ne démarre pas

1. **Android Studio** :
   - Ouvrez Android Studio
   - Ouvrez AVD Manager (Tools > Device Manager)
   - Créez/lancez un émulateur

2. **Vérifier les licenses Android** :
   ```powershell
   flutter doctor --android-licenses
   ```

### Erreurs de permissions

1. **Android** : Accédez aux paramètres de l'app dans l'émulateur
2. **iOS** : Les permissions sont demandées à l'exécution

---

## 📱 Appareils de Test Recommandés

### Android
- **API Level** : 21+ (Android 5.0+)
- **Émulateur recommandé** : Pixel 5 avec Android 11+

### iOS
- **Version** : iOS 12.0+
- **Simulateur recommandé** : iPhone 12 avec iOS 15+

### Test Physique
- **Android** : Connectez votre téléphone via USB et activez le mode développeur
- **iOS** : Connectez votre iPhone via USB (nécessite un compte développeur Apple)

---

## ✅ Checklist de Démarrage Rapide

Pour un test rapide, suivez cette checklist :

- [ ] Backend API démarré sur `http://localhost:8000`
- [ ] QR codes générés (optionnel)
- [ ] Émulateur/simulateur lancé
- [ ] Application Flutter lancée avec `flutter run`
- [ ] Vérifier les logs pour la connexion API
- [ ] Tester le scan QR
- [ ] Vérifier l'authentification
- [ ] Tester le tableau de bord
- [ ] Tester les autres fonctionnalités

---

## 🎯 Prochaines Étapes

Après avoir testé manuellement :

1. **Écrire des tests unitaires** pour les services
2. **Écrire des tests de widgets** pour les écrans
3. **Écrire des tests d'intégration** pour le flux complet
4. **Configurer CI/CD** pour les tests automatiques

---

**Bon test ! 🚀**

Pour plus de détails, consultez :
- `SETUP_LOCAL.md` - Guide de configuration complet
- `RESUME_CONFIGURATION.md` - Résumé de la configuration

