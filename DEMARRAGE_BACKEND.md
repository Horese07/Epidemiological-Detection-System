# 🚀 Guide de Démarrage du Backend

## Problème : ModuleNotFoundError: No module named 'Crypto'

Si vous rencontrez cette erreur, suivez ces étapes :

## ✅ Solution Rapide

### Étape 1 : Activer l'environnement virtuel

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi

# Activer l'environnement virtuel
.\venv\Scripts\Activate.ps1
```

### Étape 2 : Installer les dépendances manquantes

```powershell
# Installer pycryptodome (module Crypto)
pip install pycryptodome

# Ou réinstaller toutes les dépendances
pip install -r requirements.txt
```

### Étape 3 : Démarrer le serveur

```powershell
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

## 🔧 Démarrer avec le Script

Si vous avez encore des problèmes, utilisez le script :

```powershell
.\start_backend.ps1
```

Le script va automatiquement :
1. ✅ Vérifier que Python est installé
2. ✅ Créer/activer l'environnement virtuel si nécessaire
3. ✅ Installer toutes les dépendances
4. ✅ Démarrer le serveur

## 📋 Vérifier que le Backend Fonctionne

Une fois le serveur démarré, vous devriez voir :

```
INFO:     Uvicorn running on http://0.0.0.0:8000 (Press CTRL+C to quit)
INFO:     Started reloader process
INFO:     Started server process
INFO:     Waiting for application startup.
INFO:     Application startup complete.
```

Ensuite, ouvrez votre navigateur sur :
- **http://localhost:8000** - Page d'accueil de l'API
- **http://localhost:8000/docs** - Documentation interactive Swagger

## 🐛 Résolution de Problèmes

### Erreur : "No module named 'Crypto'"

**Solution** :
```powershell
pip install pycryptodome
```

### Erreur : "Port 8000 already in use"

**Solution** :
1. Trouver le processus qui utilise le port :
   ```powershell
   netstat -ano | findstr :8000
   ```
2. Arrêter le processus ou changer le port dans `start_backend.ps1`

### Erreur : "Python is not recognized"

**Solution** :
1. Vérifier que Python est installé :
   ```powershell
   python --version
   ```
2. Si Python n'est pas trouvé, installez-le depuis python.org

### L'environnement virtuel n'existe pas

**Solution** :
```powershell
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

## 📝 Dépendances Principales

- **fastapi** - Framework web
- **uvicorn** - Serveur ASGI
- **pycryptodome** - Cryptographie (module Crypto)
- **cryptography** - Utilitaires de cryptographie
- **python-jose** - JWT tokens
- **qrcode** - Génération de QR codes
- **pillow** - Traitement d'images

## ✅ Checklist

- [ ] Python 3.8+ installé
- [ ] Environnement virtuel créé (`venv/`)
- [ ] Dépendances installées (`pip install -r requirements.txt`)
- [ ] Port 8000 libre
- [ ] Serveur démarré avec `uvicorn main:app --reload --host 0.0.0.0 --port 8000`
- [ ] API accessible sur http://localhost:8000
- [ ] Documentation accessible sur http://localhost:8000/docs

---

**Une fois le backend démarré, vous pouvez lancer l'application Flutter ! 🚀**

