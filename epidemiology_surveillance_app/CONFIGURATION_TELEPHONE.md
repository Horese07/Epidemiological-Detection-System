# 📱 Configuration pour Tester avec Téléphone Portable

## ✅ Configuration Effectuée

- ✅ Mode démo **désactivé** (`_devModeBypass = false`)
- ✅ L'application demande maintenant le scan QR au démarrage
- ✅ QR code de test prêt : `qr_test_scannable.png`

## 🎯 Pour Tester avec Votre Téléphone

### Important : Accès Réseau

Quand vous testez depuis un téléphone portable (pas un émulateur), l'application Flutter et le backend doivent être accessibles depuis votre réseau local.

## 📋 Étapes Complètes

### Étape 1 : Trouver l'IP de Votre Ordinateur

```powershell
ipconfig
```

Cherchez "Adresse IPv4" sous votre connexion WiFi (ex: `192.168.1.100`)

**Notez cette IP** - vous en aurez besoin pour les prochaines étapes.

### Étape 2 : Démarrer le Backend (Déjà Accessible)

Le backend est déjà configuré avec `--host 0.0.0.0`, donc il est accessible depuis le réseau local :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**Vérifier** :
- Depuis l'ordinateur : `http://localhost:8000`
- Depuis le téléphone (même WiFi) : `http://192.168.1.100:8000` (remplacez par votre IP)

### Étape 3 : Configurer l'API pour le Téléphone

**IMPORTANT** : Pour que l'application sur votre téléphone accède au backend, vous devez :

**Option A : Modifier temporairement `app_config.dart`**

Si votre téléphone utilise Chrome Web (pas un émulateur), l'application détecte Web et utilise `localhost:8000`, mais depuis un téléphone, il faut l'IP de l'ordinateur.

**Temporairement**, modifiez `lib/config/app_config.dart` :

```dart
Environment.local: Config(
  apiBaseUrl: 'http://192.168.1.100:8000', // REMPLACEZ par VOTRE IP
  apiBaseUrlIOS: 'http://192.168.1.100:8000', // REMPLACEZ par VOTRE IP
  ...
)
```

Puis redémarrez Flutter.

**Option B : Modifier `api_service.dart` pour détecter automatiquement**

Je peux mettre à jour le code pour détecter si c'est Web depuis un téléphone et utiliser l'IP locale automatiquement.

### Étape 4 : Lancer Flutter Accessible sur le Réseau

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter run -d chrome --web-hostname 0.0.0.0 --web-port 52653
```

Cela rendra l'application accessible sur :
- `http://localhost:52653/` (depuis l'ordinateur)
- `http://192.168.1.100:52653/` (depuis le téléphone sur le même WiFi)

### Étape 5 : Afficher le QR Code

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
start qr_test_scannable.png
```

### Étape 6 : Sur Votre Téléphone

1. **Connectez-vous au même WiFi** que votre ordinateur

2. **Ouvrez Chrome** (ou votre navigateur)

3. **Allez sur** : `http://192.168.1.100:52653/`
   - Remplacez `192.168.1.100` par VOTRE IP

4. **Autorisez la caméra** quand demandé

5. **L'écran de scan QR apparaît**

6. **Pointez la caméra** vers le QR code affiché sur l'ordinateur

7. **Scannez** - l'application détecte automatiquement

## 🔧 Configuration Automatique (Recommandée)

Je peux mettre à jour le code pour détecter automatiquement l'IP locale quand l'application tourne sur Web. Voulez-vous que je le fasse ?

---

**Suivez les étapes ci-dessus et testez ! 🚀**

