import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../models/alert.dart';
import '../models/environment.dart';
import 'security_service.dart';

class MQTTService {
  static MqttServerClient? _client;
  static const String _broker = 'mqtt.example.com'; // À remplacer par votre broker
  static const int _port = 8883;
  static const String _clientId = 'epidemiology_app';
  
  static final StreamController<Alert> _alertController = StreamController<Alert>.broadcast();
  static final StreamController<EnvironmentData> _environmentController = StreamController<EnvironmentData>.broadcast();
  static final StreamController<Map<String, dynamic>> _dailyInfoController = StreamController<Map<String, dynamic>>.broadcast();
  
  static Stream<Alert> get alertStream => _alertController.stream;
  static Stream<EnvironmentData> get environmentStream => _environmentController.stream;
  static Stream<Map<String, dynamic>> get dailyInfoStream => _dailyInfoController.stream;

  // Initialiser la connexion MQTT
  static Future<void> initialize() async {
    _client = MqttServerClient(_broker, _clientId);
    _client!.port = _port;
    _client!.secure = true;
    _client!.securityContext = SecurityContext.defaultContext;
    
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
      if (topic.startsWith('alert/')) {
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
      final encryptedData = json.decode(encryptedMessage);
      final privateKey = await SecurityService.getPrivateKey();
      
      if (privateKey == null) return;
      
      final decryptedMessage = await SecurityService.decryptData({
        'iv': encryptedData['iv'],
        'ct': encryptedData['ct'],
        'ts': encryptedData['ts'],
      }, privateKey);
      
      final alertData = json.decode(decryptedMessage);
      final alert = Alert(
        id: alertData['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        type: alertData['type'] ?? 'contact',
        title: alertData['title'] ?? 'Alerte de contact',
        message: alertData['message'] ?? 'Contact rapproché détecté',
        timestamp: DateTime.parse(alertData['timestamp'] ?? DateTime.now().toIso8601String()),
        metadata: alertData['metadata'] ?? {},
      );
      
      _alertController.add(alert);
    } catch (e) {
      print('Erreur lors du déchiffrement de l\'alerte: $e');
    }
  }

  // Gérer les messages de données environnementales
  static void _handleEnvironmentMessage(String message) {
    try {
      final data = json.decode(message);
      final environmentData = EnvironmentData(
        zoneId: data['zone_id'] ?? '',
        zoneName: data['zone_name'] ?? 'Zone inconnue',
        airQuality: (data['air_quality'] ?? 0).toDouble(),
        temperature: (data['temperature'] ?? 20).toDouble(),
        humidity: (data['humidity'] ?? 50).toDouble(),
        crowdLevel: data['crowd_level'] ?? 0,
        lastUpdate: DateTime.parse(data['last_update'] ?? DateTime.now().toIso8601String()),
      );
      
      _environmentController.add(environmentData);
    } catch (e) {
      print('Erreur lors du traitement des données environnementales: $e');
    }
  }

  // Gérer les messages d'information quotidienne
  static void _handleDailyInfoMessage(String message) {
    try {
      final data = json.decode(message);
      _dailyInfoController.add(data);
    } catch (e) {
      print('Erreur lors du traitement des informations quotidiennes: $e');
    }
  }

  // S'abonner aux topics MQTT
  static Future<void> subscribeToTopics(String publicToken) async {
    if (_client == null || _client!.connectionStatus!.state != MqttConnectionState.connected) {
      await initialize();
    }
    
    // S'abonner aux alertes personnelles
    _client!.subscribe('alert/$publicToken', MqttQos.atLeastOnce);
    
    // S'abonner aux données environnementales de la zone
    _client!.subscribe('zone/+', MqttQos.atLeastOnce);
    
    // S'abonner aux informations quotidiennes
    _client!.subscribe('info/daily', MqttQos.atLeastOnce);
  }

  // Se désabonner des topics
  static void unsubscribeFromTopics(String publicToken) {
    if (_client == null) return;
    
    _client!.unsubscribe('alert/$publicToken');
    _client!.unsubscribe('zone/+');
    _client!.unsubscribe('info/daily');
  }

  // Publier un message
  static Future<void> publish(String topic, Map<String, dynamic> message) async {
    if (_client == null || _client!.connectionStatus!.state != MqttConnectionState.connected) {
      throw Exception('Client MQTT non connecté');
    }
    
    final builder = MqttClientPayloadBuilder();
    builder.addString(json.encode(message));
    
    _client!.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
  }

  // Déconnecter le client MQTT
  static void disconnect() {
    if (_client != null) {
      _client!.disconnect();
      _client = null;
    }
    
    _alertController.close();
    _environmentController.close();
    _dailyInfoController.close();
  }

  // Vérifier si le client est connecté
  static bool get isConnected {
    return _client != null && _client!.connectionStatus!.state == MqttConnectionState.connected;
  }
}