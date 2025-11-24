# 🔧 Résolution des Problèmes Courants

## ❌ Problème 1 : ERR_CONNECTION_REFUSED sur localhost:8000

**Symptôme** : Le navigateur affiche "Ce site est inaccessible" ou "ERR_CONNECTION_REFUSED"

**Cause** : Le backend API n'est pas démarré

### Solution

1. **Vérifier que le backend est démarré** :
   ```powershell
   cd backend/api/Epidemiological-Detection-System-fastapi
   
   # Activer l'environnement virtuel
   .\venv\Scripts\Activate.ps1
   
   # Installer les dépendances si nécessaire
   pip install -r requirements.txt
   
   # Démarrer le serveur
   python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
   ```

2. **Vérifier que le serveur fonctionne** :
   - Ouvrez http://localhost:8000 dans votre navigateur
   - Vous devriez voir un JSON avec les routes de l'API

3. **Vérifier les logs** :
   - Dans le terminal où vous avez lancé uvicorn, vous devriez voir :
   ```
   INFO:     Uvicorn running on http://0.0.0.0:8000
   INFO:     Application startup complete.
   ```

---

## ❌ Problème 2 : ModuleNotFoundError: No module named 'Crypto'

**Symptôme** : Erreur lors du démarrage du backend

**Cause** : Le module `pycryptodome` n'est pas installé

### Solution

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
pip install pycryptodome
```

Ou réinstaller toutes les dépendances :
```powershell
pip install -r requirements.txt
```

---

## ❌ Problème 3 : "No supported devices connected" dans Flutter

**Symptôme** : 
```
No supported devices connected.
The following devices were found, but are not supported by this project:
Windows (desktop) • windows • windows-x64
Chrome (web)      • chrome  • web-javascript
```

**Cause** : Le projet Flutter n'a pas été configuré pour supporter web/Windows

### Solution A : Ajouter le support Web/Windows (Recommandé)

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app

# Ajouter le support pour web
flutter create --platforms=web .

# Ajouter le support pour Windows
flutter create --platforms=windows .
```

Ensuite, vous pouvez lancer :
```powershell
# Sur Chrome
flutter run -d chrome

# Sur Windows desktop
flutter run -d windows
```

### Solution B : Utiliser un émulateur Android

1. **Ouvrir Android Studio**
2. **Créer/Lancer un émulateur** :
   - Tools > Device Manager
   - Créer un nouveau Virtual Device (recommandé : Pixel 5 avec Android 11+)
   - Cliquer sur Play pour lancer l'émulateur

3. **Vérifier que l'émulateur est détecté** :
   ```powershell
   flutter devices
   ```

4. **Lancer l'application** :
   ```powershell
   flutter run
   ```

---

## ❌ Problème 4 : L'application Flutter ne se connecte pas au backend

**Symptôme** : Erreurs de connexion dans les logs Flutter

**Cause** : Mauvaise URL de l'API ou backend non accessible depuis l'émulateur

### Solution

1. **Vérifier la configuration** dans `lib/config/app_config.dart` :
   ```dart
   static const Environment _environment = Environment.local;
   ```

2. **Pour Android Emulator**, l'URL doit être :
   - `http://10.0.2.2:8000` (déjà configuré)

3. **Pour iOS Simulator**, l'URL doit être :
   - `http://127.0.0.1:8000` (déjà configuré)

4. **Pour Web (Chrome)**, l'URL doit être :
   - `http://localhost:8000` (vous devez modifier `app_config.dart`)

5. **Pour Windows**, l'URL doit être :
   - `http://localhost:8000` (vous devez modifier `app_config.dart`)

### Modifier app_config.dart pour Web/Windows

Ajoutez une condition pour détecter Web/Windows :

```dart
static String getApiBaseUrl({required bool isIOS}) {
  final config = current;
  
  // Pour Web et Windows, utiliser localhost directement
  if (kIsWeb || Platform.isWindows) {
    return 'http://localhost:8000';
  }
  
  return isIOS ? config.apiBaseUrlIOS : config.apiBaseUrl;
}
```

Et ajouter l'import nécessaire :
```dart
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
```

---

## ✅ Checklist de Vérification

Avant de lancer les tests, vérifiez :

### Backend
- [ ] Python 3.8+ installé
- [ ] Environnement virtuel créé et activé
- [ ] Toutes les dépendances installées (`pip install -r requirements.txt`)
- [ ] `pycryptodome` installé (`pip install pycryptodome`)
- [ ] Backend démarré sur le port 8000
- [ ] API accessible sur http://localhost:8000
- [ ] Documentation accessible sur http://localhost:8000/docs

### Application Flutter
- [ ] Flutter installé et configuré
- [ ] Dépendances Flutter installées (`flutter pub get`)
- [ ] Code généré (`flutter pub run build_runner build --delete-conflicting-outputs`)
- [ ] Support web/Windows ajouté (si nécessaire)
- [ ] Émulateur Android lancé (si vous testez sur Android)
- [ ] Configuration API correcte dans `app_config.dart`

---

## 🚀 Commandes Rapides de Dépannage

```powershell
# Vérifier Python
python --version

# Vérifier Flutter
flutter doctor

# Vérifier que le port 8000 est libre
netstat -ano | findstr :8000

# Lister les appareils Flutter
flutter devices

# Lister les émulateurs disponibles
flutter emulators

# Nettoyer le projet Flutter
flutter clean
flutter pub get
```

---

**Pour plus d'aide, consultez :**
- `DEMARRAGE_BACKEND.md` - Guide de démarrage du backend
- `GUIDE_DEMARRAGE_TESTS.md` - Guide complet des tests
- `SETUP_LOCAL.md` - Configuration de l'environnement

