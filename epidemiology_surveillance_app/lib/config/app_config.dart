import 'package:flutter/foundation.dart' show kIsWeb;

/// Configuration de l'application
/// Permet de facilement basculer entre environnement local et production
class AppConfig {
  // Lecture de l'environnement depuis --dart-define (default: local)
  static const String _envName =
      String.fromEnvironment('APP_ENV', defaultValue: 'local');
  static const Environment _environment =
      _envName == 'production' ? Environment.production : Environment.local;

  // Valeurs production surchargeables via --dart-define
  static const String _prodApiBase =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.102.1.254:8080');
  static const String _prodApiBaseIOS =
      String.fromEnvironment('API_BASE_URL_IOS', defaultValue: _prodApiBase);
  static const String _prodApiBaseWeb =
      String.fromEnvironment('API_BASE_URL_WEB', defaultValue: _prodApiBase);
  static const String _prodMqttBroker =
      String.fromEnvironment('MQTT_BROKER', defaultValue: 'mqtt.example.com');
  static const int _prodMqttPort =
      int.fromEnvironment('MQTT_PORT', defaultValue: 8883);
  static const bool _prodMqttSecure =
      bool.fromEnvironment('MQTT_SECURE', defaultValue: true);
  
  // Configuration des environnements
  static const Map<Environment, Config> _configs = {
    Environment.local: Config(
      apiBaseUrl: 'http://127.0.0.1:8000', // localhost via ADB port forwarding pour appareil physique Android
      apiBaseUrlIOS: 'http://127.0.0.1:8000', // Pour iOS Simulator
      apiBaseUrlWeb: 'http://127.0.0.1:8000', // Pour Web (Chrome/Edge)
      mqttBroker: 'test.mosquitto.org', // Broker MQTT de test public
      mqttPort: 1883,
      mqttSecure: false,
    ),
    Environment.production: Config(
      apiBaseUrl: _prodApiBase,
      apiBaseUrlIOS: _prodApiBaseIOS,
      apiBaseUrlWeb: _prodApiBaseWeb,
      mqttBroker: _prodMqttBroker,
      mqttPort: _prodMqttPort,
      mqttSecure: _prodMqttSecure,
    ),
  };
  
  static Config get current => _configs[_environment]!;
  
  // Helper pour obtenir l'URL de base selon la plateforme
  static String getApiBaseUrl({required bool isIOS}) {
    final config = current;
    // Détecter Web et utiliser localhost
    if (kIsWeb) {
      return config.apiBaseUrlWeb;
    }
    // iOS utilise une URL différente pour le simulateur
    if (isIOS) {
      return config.apiBaseUrlIOS;
    }
    // Android ou autres plateformes
    return config.apiBaseUrl;
  }
  
  // Vérifier si on est en mode développement
  static bool get isDevelopment => _environment == Environment.local;
  
  // Afficher la configuration actuelle (pour debug)
  static void printConfig() {
    print('🔧 Configuration actuelle:');
    print('   Environnement: $_environment');
    print('   API URL (Android): ${current.apiBaseUrl}');
    print('   API URL (iOS): ${current.apiBaseUrlIOS}');
    print('   MQTT Broker: ${current.mqttBroker}:${current.mqttPort}');
    print('   MQTT Secure: ${current.mqttSecure}');
  }
}

enum Environment {
  local,
  production,
}

class Config {
  final String apiBaseUrl;
  final String apiBaseUrlIOS;
  final String apiBaseUrlWeb;
  final String mqttBroker;
  final int mqttPort;
  final bool mqttSecure;
  
  const Config({
    required this.apiBaseUrl,
    required this.apiBaseUrlIOS,
    required this.apiBaseUrlWeb,
    required this.mqttBroker,
    required this.mqttPort,
    required this.mqttSecure,
  });
}

