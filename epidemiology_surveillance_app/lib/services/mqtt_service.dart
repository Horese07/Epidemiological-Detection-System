import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../models/alert.dart';
import '../models/environment.dart';
import '../config/app_config.dart';
import 'security_service.dart';

class MQTTService {
  static MqttServerClient? _client;
  static String get _broker => AppConfig.current.mqttBroker;
  static int get _port => AppConfig.current.mqttPort;
  static bool get _secure => AppConfig.current.mqttSecure;
  static const String _clientId = 'epidemiology_app';
  
  static final StreamController<Alert> _alertController = StreamController<Alert>.broadcast();
  static final StreamController<EnvironmentData> _environmentController = StreamController<EnvironmentData>.broadcast();
  static final StreamController<Map<String, dynamic>> _dailyInfoController = StreamController<Map<String, dynamic>>.broadcast();
  
  static Stream<Alert> get alertStream => _alertController.stream;
  static Stream<EnvironmentData> get environmentStream => _environmentController.stream;
  static Stream<Map<String, dynamic>> get dailyInfoStream => _dailyInfoController.stream;

  // Initialiser la connexion MQTT
  static Future<void> initialize() async {
    print('🔌 Initializing MQTT connection...');
    print('   Broker: $_broker');
    print('   Port: $_port');
    print('   Secure: $_secure');
    
    _client = MqttServerClient(_broker, _clientId);
    _client!.port = _port;
    _client!.secure = _secure;
    if (_secure) {
      _client!.securityContext = SecurityContext.defaultContext;
    }
    
    final connMess = MqttConnectMessage()
        .withClientIdentifier(_clientId)
        .withWillTopic('willtopic')
        .withWillMessage('My Will message')
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    
    _client!.connectionMessage = connMess;
    
    try {
      await _client!.connect();
      _setupListeners();
    } catch (e) {
      throw Exception('Erreur de connexion MQTT: $e');
    }
  }

  // Configurer les écouteurs pour les différents topics
  static void _setupListeners() {
    if (_client == null || _client!.connectionStatus!.state != MqttConnectionState.connected) {
      return;
    }

    // S'abonner au topic des alertes chiffrées
    _client!.subscribe('epidemic/alerts/encrypted', MqttQos.atLeastOnce);
    _client!.subscribe('alert/#', MqttQos.atLeastOnce);
    _client!.subscribe('zone/#', MqttQos.atLeastOnce);
    _client!.subscribe('info/daily', MqttQos.atLeastOnce);

    _client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
      for (final message in messages) {
        final topic = message.topic;
        final payload = message.payload as MqttPublishMessage;
        final messageText = MqttPublishPayload.bytesToStringAsString(payload.payload.message);
        
        _handleMessage(topic, messageText);
      }
    });
  }

  // Gérer les messages reçus selon le topic
  static void _handleMessage(String topic, String message) async {
    try {
      if (topic == 'epidemic/alerts/encrypted' || topic.startsWith('alert/')) {
        await _handleAlertMessage(message);
      } else if (topic.startsWith('zone/')) {
        _handleEnvironmentMessage(message);
      } else if (topic == 'info/daily') {
        _handleDailyInfoMessage(message);
      }
    } catch (e) {
      print('Erreur lors du traitement du message: $e');
    }
  }

  // Gérer les messages d'alerte chiffrés
  static Future<void> _handleAlertMessage(String encryptedMessage) async {
    try {
      final messageData = json.decode(encryptedMessage);
      
      // Vérifier si c'est une alerte chiffrée pour un contact spécifique
      if (messageData['alert_type'] == 'encrypted' && 
          messageData['encrypted_alert'] != null &&
          messageData['target_hash'] != null) {
        // C'est une alerte chiffrée, vérifier si elle nous concerne
        final braceletId = await SecurityService.getBraceletId();
        
        if (braceletId == null || braceletId.isEmpty) {
          print('⚠️ No bracelet ID, cannot decrypt alert');
          return;
        }
        
        // Vérifier si l'alerte est pour nous (target_hash correspond à notre braceletId)
        final targetHash = messageData['target_hash'] as String;
        
        // L'alerte est chiffrée avec le to_hash du contact cible
        // On doit essayer de déchiffrer avec notre bracelet ID
        // Si ça fonctionne, c'est pour nous
        try {
          final encryptedAlert = messageData['encrypted_alert'] as String;
          final decryptedAlert = await _decryptAlertForTarget(encryptedAlert, braceletId);
          
          if (decryptedAlert != null) {
            // On a réussi à déchiffrer, c'est pour nous!
            final alertData = json.decode(decryptedAlert);
            final alert = Alert(
              id: alertData['alert_id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
              type: 'contact',
              title: alertData['title'] ?? 'Alerte',
              message: alertData['message'] ?? '',
              timestamp: DateTime.now(),
              metadata: {
                'disease_name': alertData['disease_name'] ?? 'Unknown',
                'severity': alertData['severity'] ?? 'moderate',
                'patient_hash': alertData['patient_hash'] ?? '',
              },
            );
            
            _alertController.add(alert);
            print('✅ Alerte déchiffrée et reçue: ${alert.title}');
          } else {
            // On n'a pas pu déchiffrer, ce n'est pas pour nous
            print('⚠️ Alert encrypted but not for this device (target: ${targetHash.substring(0, 8)}...)');
          }
        } catch (e) {
          // Erreur de déchiffrement, ce n'est probablement pas pour nous
          print('⚠️ Cannot decrypt alert (not for this device): $e');
          return;
        }
        return;
      }
      
      // Ancien format (pour compatibilité)
      final encryptedData = json.decode(encryptedMessage);
      final privateKey = await SecurityService.getPrivateKey();
      
      if (privateKey == null) return;
      
      final decryptedMessage = await SecurityService.decryptData({
        'iv': encryptedData['iv'],
        'ct': encryptedData['ct'],
        'ts': encryptedData['ts'],
      }, privateKey);
      
      final alertData = json.decode(decryptedMessage);
      final alert = Alert.fromJson(alertData);
      _alertController.add(alert);
    } catch (e) {
      print('Erreur lors du traitement de l\'alerte: $e');
    }
  }

  // Essayer de déchiffrer une alerte pour une cible spécifique
  // L'alerte est chiffrée avec l'UUID du contact cible (bracelet ID)
  // On utilise notre bracelet ID pour déchiffrer - si ça fonctionne, c'est pour nous
  static Future<String?> _decryptAlertForTarget(String encryptedAlert, String braceletId) async {
    try {
      // Le backend utilise AES-GCM avec l'UUID comme clé (dérivée via SHA-256)
      // L'encryptedAlert est au format: iv:ct:tag
      final parts = encryptedAlert.split(':');
      if (parts.length != 3) {
        print('⚠️ Format d\'alerte invalide');
        return null;
      }
      
      // Utiliser SecurityService pour déchiffrer avec le bracelet ID
      // Le backend chiffre avec encrypt_data_with_uuid qui utilise SHA-256(uuid) comme clé
      // SecurityService utilise HKDF avec le braceletId comme clé privée
      // On doit utiliser le braceletId directement comme clé pour déchiffrer
      
      try {
        // Dériver la clé depuis le bracelet ID (comme le backend avec SHA-256)
        final decrypted = await SecurityService.decryptDataWithBraceletId(
          encryptedAlert,
          braceletId,
        );
        
        return decrypted;
      } catch (e) {
        // Si le déchiffrement échoue, ce n'est probablement pas pour nous
        print('⚠️ Échec déchiffrement alerte (pas pour ce device): $e');
        return null;
      }
    } catch (e) {
      print('❌ Erreur déchiffrement alerte: $e');
      return null;
    }
  }

  // Gérer les messages d'environnement
  static void _handleEnvironmentMessage(String message) {
    try {
      final data = json.decode(message);
      final environment = EnvironmentData.fromJson(data);
      _environmentController.add(environment);
    } catch (e) {
      print('Erreur lors du traitement du message environnement: $e');
    }
  }

  // Gérer les messages d'info quotidienne
  static void _handleDailyInfoMessage(String message) {
    try {
      final data = json.decode(message);
      _dailyInfoController.add(data);
    } catch (e) {
      print('Erreur lors du traitement du message info quotidienne: $e');
    }
  }

  // Déconnecter du broker MQTT
  static void disconnect() {
    if (_client != null) {
      _client!.disconnect();
      _client = null;
    }
  }
}
