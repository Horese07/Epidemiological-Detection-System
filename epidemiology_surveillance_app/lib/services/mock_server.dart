import 'dart:convert';
import 'dart:math' as math;
import '../models/alert.dart';
import '../models/environment.dart';
import '../models/health_service.dart';

/// Serveur mock pour le développement et les tests
class MockServer {
  static final math.Random _random = math.Random();

  /// Simuler la réponse d'authentification
  static Map<String, dynamic> mockAuthResponse(String publicToken) {
    return {
      'privateKey': _generatePrivateKey(publicToken),
      'publicKey': _generatePublicKey(),
      'serverPublicKey': _generateServerPublicKey(),
    };
  }

  /// Simuler des données environnementales
  static EnvironmentData mockEnvironmentData() {
    final zones = [
      'Bloc A - Étage 1',
      'Bloc A - Étage 2',
      'Bloc B - Rez-de-chaussée',
      'Bloc C - Étage 3',
      'Espace commun - Hall',
    ];

    return EnvironmentData(
      zoneId: 'zone_${_random.nextInt(1000)}',
      zoneName: zones[_random.nextInt(zones.length)],
      airQuality: 20 + _random.nextDouble() * 180, // 20-200
      temperature: 18 + _random.nextDouble() * 12, // 18-30°C
      humidity: 30 + _random.nextDouble() * 40, // 30-70%
      crowdLevel: _random.nextInt(50), // 0-50 personnes
      lastUpdate:
          DateTime.now().subtract(Duration(minutes: _random.nextInt(60))),
    );
  }

  /// Simuler une alerte de contact
  static Alert mockContactAlert() {
    final distances = ['1.2 m', '0.8 m', '1.5 m', '2.1 m'];
    final durations = ['15 min', '8 min', '23 min', '12 min'];

    return Alert(
      id: 'alert_${DateTime.now().millisecondsSinceEpoch}',
      type: 'contact',
      title: 'Contact rapproché détecté',
      message:
          'Un contact rapproché a été détecté. Veuillez prendre les précautions nécessaires.',
      timestamp:
          DateTime.now().subtract(Duration(minutes: _random.nextInt(120))),
      metadata: {
        'distance': distances[_random.nextInt(distances.length)],
        'duration': durations[_random.nextInt(durations.length)],
        'location': 'Bloc A - Étage 2',
      },
    );
  }

  /// Simuler une alerte de qualité d'air
  static Alert mockAirQualityAlert() {
    final levels = ['modérée', 'mauvaise', 'très mauvaise'];

    return Alert(
      id: 'alert_${DateTime.now().millisecondsSinceEpoch}',
      type: 'air_quality',
      title: 'Alerte qualité de l\'air',
      message:
          'La qualité de l\'air est actuellement ${levels[_random.nextInt(levels.length)]}.',
      timestamp:
          DateTime.now().subtract(Duration(minutes: _random.nextInt(60))),
      metadata: {
        'aqi': (100 + _random.nextInt(100)).toString(),
        'recommendation': 'Évitez les activités extérieures',
      },
    );
  }

  /// Simuler des services de santé
  static List<HealthService> mockHealthServices(
      double latitude, double longitude) {
    final serviceTypes = [
      {'type': 'hospital', 'icon': '🏥', 'label': 'Hôpital'},
      {'type': 'emergency', 'icon': '🚑', 'label': 'Urgences'},
      {'type': 'laboratory', 'icon': '🧪', 'label': 'Laboratoire'},
      {'type': 'pharmacy', 'icon': '💊', 'label': 'Pharmacie'},
      {'type': 'disinfection', 'icon': '🧼', 'label': 'Désinfection'},
    ];

    final names = [
      'Centre Hospitalier',
      'Clinique Médicale',
      'Laboratoire d\'Analyses',
      'Pharmacie Centrale',
      'Point de Désinfection',
      'Hôpital Universitaire',
      'Urgences Médicales',
      'Laboratoire de Biologie',
      'Pharmacie de Garde',
      'Station de Désinfection',
    ];

    final addresses = [
      '123 Rue de la Santé, 75013 Paris',
      '456 Avenue Médicale, 75014 Paris',
      '789 Boulevard Hospitalier, 75015 Paris',
      '321 Rue des Soignants, 75016 Paris',
      '654 Avenue de la Prévention, 75017 Paris',
    ];

    final services = <HealthService>[];

    for (int i = 0; i < 15; i++) {
      final typeData = serviceTypes[_random.nextInt(serviceTypes.length)];
      final lat = latitude + (_random.nextDouble() - 0.5) * 0.02;
      final lng = longitude + (_random.nextDouble() - 0.5) * 0.02;

      services.add(HealthService(
        id: 'service_$i',
        name: names[_random.nextInt(names.length)],
        type: typeData['type'] as String,
        address: addresses[_random.nextInt(addresses.length)],
        latitude: lat,
        longitude: lng,
        phone: _generatePhoneNumber(),
        hours: _generateOpeningHours(),
        distance: _calculateDistance(latitude, longitude, lat, lng),
      ));
    }

    return services;
  }

  /// Simuler un conseil du jour
  static Map<String, dynamic> mockDailyTip() {
    final tips = [
      {
        'id': DateTime.now().day,
        'title': 'Lavez-vous les mains',
        'body':
            'Lavez-vous les mains régulièrement avec du savon pendant au moins 20 secondes. Utilisez du gel hydroalcoolique si le savon n\'est pas disponible.',
        'icon': 'hand-wash',
      },
      {
        'id': DateTime.now().day,
        'title': 'Port du masque',
        'body':
            'Portez un masque dans les espaces publics clos, surtout lorsque la distanciation physique est difficile à maintenir.',
        'icon': 'mask',
      },
      {
        'id': DateTime.now().day,
        'title': 'Distanciation physique',
        'body':
            'Maintenez une distance d\'au moins 1 mètre avec les autres personnes, surtout dans les espaces publics.',
        'icon': 'distance',
      },
      {
        'id': DateTime.now().day,
        'title': 'Aération des espaces',
        'body':
            'Aérez régulièrement les espaces clos en ouvrant les fenêtres pendant au moins 15 minutes plusieurs fois par jour.',
        'icon': 'air',
      },
      {
        'id': DateTime.now().day,
        'title': 'Geste de respiration',
        'body':
            'Toussez ou éternuez dans votre coude plié ou dans un mouchoir à usage unique. Jetez le mouchoir immédiatement après usage.',
        'icon': 'cough',
      },
    ];

    return tips[_random.nextInt(tips.length)];
  }

  // Helper methods
  static String _generatePrivateKey(String publicToken) {
    final bytes = List<int>.generate(32, (i) => _random.nextInt(256));
    return base64.encode(bytes);
  }

  static String _generatePublicKey() {
    final bytes = List<int>.generate(32, (i) => _random.nextInt(256));
    return base64.encode(bytes);
  }

  static String _generateServerPublicKey() {
    final bytes = List<int>.generate(32, (i) => _random.nextInt(256));
    return base64.encode(bytes);
  }

  static String _generatePhoneNumber() {
    final prefix = 6 + _random.nextInt(4);
    final number = _random.nextInt(100000000);
    return '+33$prefix${number.toString().padLeft(8, '0')}';
  }

  static String _generateOpeningHours() {
    final days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final startHour = 8 + _random.nextInt(4);
    final endHour = 17 + _random.nextInt(5);

    return '${days.join('-')} ${startHour}h-${endHour}h';
  }

  static double _calculateDistance(
      double lat1, double lng1, double lat2, double lng2) {
    // Formule de Haversine pour calculer la distance entre deux points GPS
    const R = 6371.0; // Rayon de la Terre en km
    final dLat = math.pi / 180 * (lat2 - lat1);
    final dLng = math.pi / 180 * (lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(math.pi / 180 * lat1) *
            math.cos(math.pi / 180 * lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return R * c;
  }
}
