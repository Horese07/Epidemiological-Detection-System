# Application Mobile de Surveillance Épidémiologique

## 📱 Description

Application mobile sécurisée et anonyme développée en **Flutter** pour recevoir des alertes de contact Covid-like, consulter la qualité de l'environnement, et accéder à des services de santé. L'authentification se fait par **scan d'un QR-code** gravé sur chaque bracelet ESP32.

## 🔐 Architecture de Sécurité

### Clé privée et authentification
- Chaque bracelet possède un **UUID SHA-256** (32 bytes) gravé en usine
- Le QR-code affiche uniquement les **8 premiers caractères** (token public)
- Processus de connexion sécurisé avec chiffrement AES-256-GCM

### Flux d'authentification
1. Scan du QR-code → Récupération du token public
2. Appel API `POST /api/v1/auth` avec token + device_id
3. Récupération de la clé privée complète chiffrée
4. Stockage sécurisé dans Flutter Secure Storage

## 🚀 Fonctionnalités

### ✅ Fonctionnalités implémentées
- **Scan QR Code** avec caméra intégrée
- **Authentification sécurisée** avec stockage des clés
- **Tableau de bord** en temps réel avec données environnementales
- **Système de notifications** pour les alertes et conseils
- **Carte interactive** avec services de santé à proximité
- **Gestion de l'anonymat** et paramètres de confidentialité
- **Chiffrement AES-256-GCM** pour les communications
- **Connexion MQTT** sécurisée pour les messages en temps réel

### 📊 Tableau de bord
- Qualité de l'air (MQ135)
- Température et humidité (DHT11)
- Niveau de foule (calculé par nombre de bracelets détectés)
- Alertes récentes et statistiques

### 🔔 Notifications
- Alertes de contact chiffrées
- Conseils du jour (topic MQTT `info/daily`)
- Notifications de qualité d'air
- Paramètres de notification configurables

### 🗺️ Carte et services
- Localisation GPS
- Marqueurs pour :
  - 🏥 Hôpitaux publics
  - 🚑 Urgences
  - 🧪 Laboratoires de dépistage
  - 💊 Pharmacies
  - 🧼 Points de désinfection

## 🛠️ Stack Technique

### Dépendances principales
```yaml
# Authentification et sécurité
flutter_secure_storage: ^9.2.2
crypto: ^3.0.3
cryptography: ^2.7.0

# QR Code Scanner
qr_code_scanner: ^1.0.1
permission_handler: ^11.3.1

# MQTT Client
mqtt_client: ^10.4.0

# API REST
dio: ^5.4.3+1
retrofit: ^4.2.0

# Carte et localisation
flutter_map: ^6.1.0
latlong2: ^0.9.1
geolocator: ^12.0.0

# Notifications
awesome_notifications: ^0.9.3
```

## 📋 Installation et configuration

### Prérequis
- Flutter SDK 3.0+
- Dart SDK 2.17+
- Android Studio / Xcode
- Git

### Étapes d'installation

1. **Cloner le repository**
```bash
git clone https://github.com/votre-repo/epidemiology-surveillance-app.git
cd epidemiology-surveillance-app
```

2. **Installer les dépendances**
```bash
flutter pub get
```

3. **Générer le code**
```bash
flutter pub run build_runner build
```

4. **Configurer l'API**
Remplacer les URLs dans `lib/services/api_service.dart`:
```dart
@RestApi(baseUrl: 'https://votre-api.com')
```

5. **Configurer MQTT**
Remplacer le broker dans `lib/services/mqtt_service.dart`:
```dart
static const String _broker = 'mqtt.votre-broker.com';
```

6. **Lancer l'application**
```bash
flutter run
```

### Configuration Android
Ajouter dans `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### Configuration iOS
Ajouter dans `ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>Camera permission is required for QR code scanning</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Location permission is required for health services map</string>
```

## 🔧 Configuration du serveur

### API REST endpoints requis
```
POST /api/v1/auth
POST /api/v1/revoke
POST /api/v1/false-positive
GET  /api/v1/health-services
DELETE /api/v1/history
```

### Topics MQTT
```
alert/{token_public}    # Alertes personnelles chiffrées
zone/{zone_id}          # Données environnementales
info/daily              # Conseils du jour
```

## 🧪 Tests

### Tests unitaires
```bash
flutter test
```

### Tests d'intégration
```bash
flutter drive --target=test_driver/app.dart
```

### Mock MQTT pour développement
Utiliser un broker MQTT de test comme Mosquitto:
```bash
mosquitto_sub -h test.mosquitto.org -t "alert/test" -v
```

## 📱 Build et déploiement

### Build Android
```bash
flutter build apk --release
flutter build appbundle --release
```

### Build iOS
```bash
flutter build ios --release
```

### Configuration de signature
Android: Configurer `key.properties`
iOS: Configurer les certificats dans Xcode

## 🔒 Sécurité et confidentialité

### Mesures de sécurité implémentées
- **Chiffrement AES-256-GCM** pour toutes les communications sensibles
- **Stockage sécurisé** des clés privées (Keychain/Keystore)
- **Anonymat complet** - aucune donnée personnelle collectée
- **TTL des données** - suppression automatique après 14 jours
- **Mode invisible** - désactivation temporaire de la géolocalisation

### Conformité RGPD
- Aucune collecte de données personnelles
- Anonymat par conception
- Droits de suppression des données
- Transparence sur les traitements

## 🤝 Contribution

1. Fork le projet
2. Créer une branche feature (`git checkout -b feature/AmazingFeature`)
3. Commit vos changements (`git commit -m 'Add some AmazingFeature'`)
4. Push vers la branche (`git push origin feature/AmazingFeature`)
5. Ouvrir une Pull Request

## 📄 Licence

Ce projet est sous licence MIT. Voir le fichier `LICENSE` pour plus de détails.

## 👥 Équipe de développement

- **Architecte Logiciel** - Design et architecture du système
- **Développeurs Flutter** - Implémentation mobile
- **Ingénieurs Sécurité** - Chiffrement et sécurité
- **DevOps** - Déploiement et infrastructure

## 📞 Support

Pour toute question ou problème :
- Créer une issue GitHub
- Contacter l'équipe de support
- Consulter la documentation technique

## 🔄 Mises à jour futures

### Roadmap
- [ ] Support des montres connectées
- [ ] Intégration avec les systèmes de santé nationaux
- [ ] Mode hors ligne amélioré
- [ ] Prédictions IA pour la qualité de l'air
- [ ] Support multilingue étendu

### Améliorations prévues
- Optimisation de la consommation batterie
- Support des capteurs environnementaux supplémentaires
- Système de récompenses pour l'engagement
- Intégration avec les assistants vocaux

---

**⚠️ Avertissement :** Cette application est conçue pour des fins de surveillance épidémiologique dans un contexte sécurisé et anonyme. Respectez toujours les réglementations locales en matière de confidentialité et de santé publique.