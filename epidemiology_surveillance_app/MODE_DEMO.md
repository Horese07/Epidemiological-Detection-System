# 🎭 Mode Démo - Navigation Sans Scan QR

## 📋 Description

Le mode démo permet de tester l'application et de naviguer vers toutes les pages sans avoir à scanner un QR code. C'est utile pour le développement et les démonstrations.

## ✅ Activation Automatique

Le mode démo est **activé par défaut** dans `main.dart` :

```dart
static const bool _devModeBypass = true; // Mode démo activé
```

Avec cette configuration, l'application démarre directement sur le **Dashboard** sans passer par l'écran de scan QR.

## 🎯 Méthodes d'Activation

### Méthode 1 : Activation Automatique au Démarrage (Actuelle)

L'application démarre directement sur le Dashboard avec des données de démo :
- **Token** : `DEV_USER_123`
- **Device ID** : `DEV_DEVICE_ID`
- **Bracelet ID** : `DEV_USER_123`

### Méthode 2 : Bouton "Mode Démo" sur l'Écran QR

Si vous arrivez sur l'écran de scan QR, vous pouvez cliquer sur le bouton **"Mode Démo (Passer le scan)"** en bas de l'écran pour activer le mode démo.

## 🔧 Configuration

### Activer/Désactiver le Mode Démo

Dans `lib/main.dart`, modifiez la constante :

```dart
class _AuthWrapperState extends State<AuthWrapper> {
  // Mettre à false pour désactiver le mode démo
  static const bool _devModeBypass = true; // true = mode démo, false = production
```

### Production

Pour la production, mettez `_devModeBypass = false` pour exiger le scan QR.

## 📱 Fonctionnalités Disponibles en Mode Démo

En mode démo, vous pouvez :
- ✅ Naviguer vers le Dashboard
- ✅ Voir les données environnementales (données mock)
- ✅ Accéder à la carte des services de santé
- ✅ Voir les alertes (données mock)
- ✅ Accéder aux paramètres
- ✅ Tester toutes les fonctionnalités de l'interface

**Note** : Les données sont simulées (mock) car le backend n'est pas réellement appelé en mode démo.

## 🐛 Résolution de Problèmes

### L'application démarre toujours sur l'écran QR

**Solution** : Vérifiez que `_devModeBypass = true` dans `main.dart`

### Le mode démo ne fonctionne pas

**Solution** :
1. Arrêtez l'application
2. Nettoyez le cache : `flutter clean`
3. Redémarrez : `flutter run`

### Voulez-vous revenir au mode normal (avec scan)

**Solution** : Mettez `_devModeBypass = false` dans `main.dart`

## 📝 Notes

- Le mode démo utilise des données simulées
- Les appels API au backend peuvent échouer en mode démo (c'est normal)
- Les données sont stockées localement mais ne sont pas synchronisées avec le backend
- Pour tester avec de vraies données, désactivez le mode démo et scannez un QR code

---

**Bon test ! 🚀**

