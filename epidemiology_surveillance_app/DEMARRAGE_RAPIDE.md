# ⚡ Démarrage Rapide des Tests

## 🚀 Méthode Rapide (Recommandée)

### Étape 1 : Démarrer le Backend API

**Ouvrez un terminal PowerShell** :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\start_backend.ps1
```

✅ **Vérifier** : Ouvrez `http://localhost:8000` dans votre navigateur

### Étape 2 : Lancer l'Application Mobile

**Ouvrez un NOUVEAU terminal PowerShell** (gardez le backend en cours d'exécution) :

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter run
```

L'application va :
1. Afficher les appareils disponibles
2. Vous demander de choisir un appareil (ou lancer automatiquement)
3. Démarrer l'application

---

## 📱 Appareils Disponibles

Actuellement, vous avez accès à :
- ✅ **Windows (desktop)** - Pour tester sur Windows
- ✅ **Chrome (web)** - Pour tester dans le navigateur
- ✅ **Edge (web)** - Pour tester dans Edge

Pour utiliser un émulateur Android :
1. Ouvrez Android Studio
2. Créez/lancez un émulateur Android
3. Relancez `flutter run`

---

## 🎯 Commandes Essentielles

### Démarrer le Backend
```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\start_backend.ps1
```

### Lancer l'Application
```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter run
```

### Lister les Appareils
```powershell
flutter devices
```

### Lister les Émulateurs Disponibles
```powershell
flutter emulators
```

### Lancer un Émulateur Spécifique
```powershell
flutter emulators --launch <emulator_id>
```

### Tests Unitaires
```powershell
flutter test
```

### Analyser le Code
```powershell
flutter analyze
```

---

## 🔄 Hot Reload

Pendant que l'application tourne :
- Appuyez sur **`r`** pour **hot reload** (recharger rapidement)
- Appuyez sur **`R`** pour **hot restart** (redémarrer complètement)
- Appuyez sur **`q`** pour **quitter**

---

## ✅ Checklist Rapide

Avant de démarrer les tests, vérifiez :

- [ ] Backend API démarré sur le port 8000
- [ ] Navigateur ouvert sur `http://localhost:8000/docs` (pour vérifier)
- [ ] Un appareil/émulateur disponible (Windows/Chrome/Android/iOS)
- [ ] Terminal prêt pour `flutter run`

---

## 🆘 Problèmes Courants

### Le backend ne démarre pas
→ Vérifiez que Python est installé : `python --version`
→ Vérifiez que le port 8000 est libre

### L'application ne se connecte pas
→ Vérifiez que le backend tourne : `http://localhost:8000`
→ Vérifiez les logs Flutter pour voir l'URL utilisée

### Aucun appareil trouvé
→ Lancez un émulateur Android depuis Android Studio
→ Ou utilisez Chrome avec `flutter run -d chrome`

---

## 📚 Documentation Complète

Pour plus de détails, consultez :
- **`GUIDE_DEMARRAGE_TESTS.md`** - Guide complet et détaillé
- **`SETUP_LOCAL.md`** - Configuration de l'environnement
- **`RESUME_CONFIGURATION.md`** - Résumé de la configuration

---

**Bon test ! 🚀**

