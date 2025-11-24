# 📱💻 Configuration : Scanner avec la Caméra du PC

## 🎯 Scénario

- ✅ **Application Flutter** : Exécutée sur le **PC dans Chrome**
- ✅ **QR Code** : Affiché sur l'**écran du téléphone** (comme image)
- ✅ **Caméra du PC** : Utilisée pour scanner le QR code sur le téléphone

## ✅ Configuration Actuelle

- ✅ Mode démo **désactivé** - L'application demande le scan QR
- ✅ QR code de test généré : `qr_test_scannable.png`

## 🚀 Étapes pour Tester

### Étape 1 : Démarrer le Backend

**Terminal PowerShell** :

```powershell
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**Vérifier** : Ouvrez `http://localhost:8000` - vous devriez voir la page d'accueil

### Étape 2 : Lancer l'Application Flutter sur Chrome (PC)

**Terminal PowerShell** :

```powershell
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter run -d chrome
```

L'application s'ouvrira automatiquement dans Chrome sur votre PC.

**Note** : L'application va demander l'accès à la caméra du PC - cliquez sur **"Autoriser"** ou **"Allow"**.

### Étape 3 : Transférer le QR Code sur Votre Téléphone

**Option A : Envoyer par WhatsApp/Email**
1. Naviguez vers : `backend/api/Epidemiological-Detection-System-fastapi/`
2. Trouvez le fichier : `qr_test_scannable.png`
3. Envoyez-le à votre téléphone par :
   - WhatsApp (vous pouvez vous l'envoyer à vous-même)
   - Email
   - Bluetooth
   - Drive/Cloud (Google Drive, OneDrive, etc.)

**Option B : Utiliser un générateur de QR code en ligne**
1. Ouvrez le fichier `qr_test_scannable.png` sur votre ordinateur
2. Utilisez un lecteur de QR code pour extraire le contenu
3. Générez un nouveau QR code en ligne avec ce contenu
4. Affichez-le sur votre téléphone

**Option C : Afficher depuis un service cloud**
1. Uploadez `qr_test_scannable.png` sur Google Drive / OneDrive
2. Ouvrez-le depuis votre téléphone
3. Affichez-le en plein écran

### Étape 4 : Ouvrir l'Image QR Code sur Votre Téléphone

1. **Ouvrez la galerie** de votre téléphone
2. **Trouvez l'image** `qr_test_scannable.png`
3. **Ouvrez-la en plein écran** (maximisez-la)
4. **Augmentez la luminosité** pour une meilleure détection

### Étape 5 : Scanner avec la Caméra du PC

1. **Sur le PC**, l'application Flutter est ouverte dans Chrome
2. **L'écran de scan QR est visible** avec la caméra du PC activée
3. **Pointez la caméra du PC** vers le QR code affiché sur votre téléphone
4. **Positionnez le téléphone** :
   - À environ 20-30 cm de la caméra
   - Face à la caméra (pas d'angle)
   - QR code bien visible et net
   - Bon éclairage (évitez les reflets)
5. **L'application détecte automatiquement** le QR code
6. **Les données sont envoyées** au backend
7. **Vous êtes authentifié** et redirigé vers le Dashboard

## 📋 Checklist

- [ ] Backend démarré sur `http://localhost:8000`
- [ ] Application Flutter lancée dans Chrome sur le PC
- [ ] Caméra du PC autorisée dans Chrome
- [ ] QR code `qr_test_scannable.png` transféré sur le téléphone
- [ ] QR code affiché en plein écran sur le téléphone
- [ ] Luminosité du téléphone augmentée
- [ ] Téléphone positionné face à la caméra du PC
- [ ] Bon éclairage (pas de reflets)

## 🎯 Positionnement Optimal

**Pour un scan réussi** :

1. **PC** :
   - Caméra du PC visible et active
   - Chrome avec l'application ouverte
   - Écran de scan QR visible

2. **Téléphone** :
   - QR code affiché en plein écran
   - Luminosité maximale
   - Téléphone tenu stable
   - À 20-30 cm de la caméra

3. **Positionnement** :
   - Téléphone face à la caméra (perpendiculaire)
   - Pas d'angle
   - Pas de reflets
   - Bon éclairage général

## 🔧 Autoriser la Caméra dans Chrome

Si Chrome demande la permission de la caméra :

1. **Cliquez sur l'icône de cadenas** (🔒) dans la barre d'adresse
2. **Sélectionnez "Autoriser"** pour l'accès à la caméra
3. **Rechargez la page** si nécessaire

**Ou** :

1. Cliquez sur les **trois points** (⋮) en haut à droite de Chrome
2. Allez dans **Paramètres** > **Confidentialité et sécurité** > **Paramètres du site**
3. Trouvez **Caméra** et autorisez pour `localhost`

## 🐛 Dépannage

### La caméra du PC ne s'active pas

**Solution** :
1. Vérifiez que la caméra du PC fonctionne (testez avec une autre app)
2. Autorisez la caméra dans Chrome (voir ci-dessus)
3. Vérifiez que la caméra n'est pas utilisée par une autre application

### Le QR code n'est pas détecté

**Solutions** :
1. **Rapprochez/éloignez** le téléphone (trouvez la bonne distance)
2. **Augmentez la luminosité** du téléphone
3. **Stabilisez** le téléphone (posez-le sur une surface)
4. **Vérifiez l'éclairage** (assez de lumière, pas de reflets)
5. **Ajustez l'angle** (téléphone face à la caméra)

### Le backend ne reçoit pas la requête

**Vérifier** :
1. Backend tourne sur `http://localhost:8000`
2. Ouvrez `http://localhost:8000` dans Chrome pour vérifier
3. Vérifiez les logs dans le terminal où tourne `uvicorn`

### Erreur 404 : Contact non trouvé

**Solution** :
1. Le contact est dans `contacts_db.json`
2. Si nécessaire, régénérez le QR code :
   ```powershell
   cd backend/api/Epidemiological-Detection-System-fastapi
   python generate_test_qr.py
   ```

## 📱 Alternative : Afficher le QR Code Directement dans le Navigateur

**Sur votre téléphone**, vous pouvez aussi :

1. **Envoyer le QR code par WhatsApp** à vous-même
2. **Ouvrir WhatsApp Web** sur votre ordinateur
3. **Afficher le QR code** dans WhatsApp Web
4. **Scanner** avec la caméra du PC

**OU** :

1. **Ouvrez Google Photos** (ou un autre service cloud)
2. **Uploadez** le QR code
3. **Ouvrez-le** depuis votre téléphone
4. **Affichez-le** en plein écran

## 🎯 Quick Start

```powershell
# Terminal 1 - Backend
cd backend/api/Epidemiological-Detection-System-fastapi
.\venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000

# Terminal 2 - Flutter (Chrome PC)
cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app
flutter run -d chrome
```

**Ensuite** :
1. ✅ Autorisez la caméra dans Chrome quand demandé
2. ✅ Transférez `qr_test_scannable.png` sur votre téléphone
3. ✅ Affichez-le en plein écran sur le téléphone
4. ✅ Pointez la caméra du PC vers le QR code
5. ✅ Scannez ! 🎉

---

**Tout est prêt ! Lancez l'application et testez le scan ! 📱💻✨**

