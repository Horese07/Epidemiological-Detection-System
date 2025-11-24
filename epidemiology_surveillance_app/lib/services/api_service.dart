import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:json_annotation/json_annotation.dart';
import '../models/health_service.dart';
import '../config/app_config.dart';
import './security_service.dart';

part 'api_service.g.dart';

// URL de base dynamique selon la plateforme et l'environnement
String _getBaseUrl() {
  // Pour Web et Windows, utiliser localhost directement
  if (kIsWeb || Platform.isWindows) {
    return 'http://localhost:8000';
  }
  
  // Pour iOS, utiliser 127.0.0.1
  if (Platform.isIOS) {
    return AppConfig.current.apiBaseUrlIOS;
  }
  
  // Pour Android, utiliser 10.0.2.2 (alias pour localhost dans l'émulateur)
  return AppConfig.current.apiBaseUrl;
}

@RestApi(baseUrl: 'http://placeholder')
abstract class ApiService {
  factory ApiService(Dio dio, {String baseUrl}) = _ApiService;

  // 🔓 PUBLIC: QR Code Scanning (Bracelet Router)
  @GET('/api/bracelet/scan')
  Future<ScanResponse> scanQRCode(
    @Query('qr') String qrData,
  );

  // 🔒 PROTECTED: Get user profile (Protected Router)
  @GET('/api/user/me')
  Future<UserProfileResponse> getUserProfile();

  // Authentification
  @POST('/api/v1/auth')
  Future<AuthResponse> authenticate(
    @Body() AuthRequest request,
  );

  // Révoquer la clé
  @POST('/api/v1/revoke')
  Future<void> revokeKey(
    @Body() RevokeRequest request,
  );

  // Signaler un faux positif
  @POST('/api/v1/false-positive')
  Future<void> reportFalsePositive(
    @Body() FalsePositiveRequest request,
  );

  // Récupérer les services de santé à proximité
  @GET('/api/v1/health-services')
  Future<List<HealthService>> getHealthServices(
    @Query('latitude') double latitude,
    @Query('longitude') double longitude,
    @Query('radius') double radius,
  );

  // Supprimer l'historique
  @DELETE('/api/v1/history')
  Future<void> deleteHistory(
    @Query('token') String publicToken,
  );
}

// 🔓 PUBLIC: Bracelet QR Scan Response
@JsonSerializable()
class ScanResponse {
  final String auth;
  final String sessionToken;
  final Map<String, dynamic> userData;

  ScanResponse({
    required this.auth,
    required this.sessionToken,
    required this.userData,
  });

  factory ScanResponse.fromJson(Map<String, dynamic> json) => _$ScanResponseFromJson(json);
  Map<String, dynamic> toJson() => _$ScanResponseToJson(this);
}

// 🔒 PROTECTED: User Profile Response
@JsonSerializable()
class UserProfileResponse {
  final String braceletId;
  final String name;
  final String email;
  final String? university;
  final String? department;

  UserProfileResponse({
    required this.braceletId,
    required this.name,
    required this.email,
    this.university,
    this.department,
  });

  factory UserProfileResponse.fromJson(Map<String, dynamic> json) => _$UserProfileResponseFromJson(json);
  Map<String, dynamic> toJson() => _$UserProfileResponseToJson(this);
}

@JsonSerializable()
class AuthRequest {
  final String publicToken;
  final String deviceId;

  AuthRequest({
    required this.publicToken,
    required this.deviceId,
  });

  factory AuthRequest.fromJson(Map<String, dynamic> json) => _$AuthRequestFromJson(json);
  Map<String, dynamic> toJson() => _$AuthRequestToJson(this);
}

@JsonSerializable()
class AuthResponse {
  final String privateKey;
  final String publicKey;
  final String serverPublicKey;

  AuthResponse({
    required this.privateKey,
    required this.publicKey,
    required this.serverPublicKey,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) => _$AuthResponseFromJson(json);
  Map<String, dynamic> toJson() => _$AuthResponseToJson(this);
}

@JsonSerializable()
class RevokeRequest {
  final String publicToken;
  final String deviceId;

  RevokeRequest({
    required this.publicToken,
    required this.deviceId,
  });

  factory RevokeRequest.fromJson(Map<String, dynamic> json) => _$RevokeRequestFromJson(json);
  Map<String, dynamic> toJson() => _$RevokeRequestToJson(this);
}

@JsonSerializable()
class FalsePositiveRequest {
  final String alertId;
  final String publicToken;
  final String reason;

  FalsePositiveRequest({
    required this.alertId,
    required this.publicToken,
    required this.reason,
  });

  factory FalsePositiveRequest.fromJson(Map<String, dynamic> json) => _$FalsePositiveRequestFromJson(json);
  Map<String, dynamic> toJson() => _$FalsePositiveRequestToJson(this);
}

class ApiClient {
  static final Dio _dio = Dio();
  static late ApiService _apiService;

  static void initialize() {
    final baseUrl = _getBaseUrl();
    
    // Afficher la configuration pour debug
    AppConfig.printConfig();
    print('🌐 API Base URL: $baseUrl');
    
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
    
    // Intercepteur pour ajouter les headers d'authentification
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Ajouter les headers nécessaires
        options.headers['Content-Type'] = 'application/json';
        options.headers['Accept'] = 'application/json';
        
        // 🔐 NEW: Add JWT Bearer token if available
        final token = await SecurityService.getSessionToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
          print('🔑 JWT Token added to request');
        }
        
        handler.next(options);
      },
      onError: (error, handler) {
        // Gérer les erreurs globalement
        if (error.response?.statusCode == 401) {
          // Token expired or invalid - user should re-scan QR
          print('❌ Unauthorized (401) - Token may be expired');
        }
        handler.next(error);
      },
    ));
    
    _apiService = ApiService(_dio, baseUrl: baseUrl);
  }

  static ApiService get instance => _apiService;

  // 🔓 NEW: Scan QR code and authenticate with backend router
  static Future<ScanResponse> scanQRCode(String qrData) async {
    try {
      print('🚀 Calling backend router: /api/bracelet/scan');
      return await _apiService.scanQRCode(qrData);
    } catch (e) {
      print('❌ QR Scan failed: $e');
      throw Exception('QR Scan failed: $e');
    }
  }

  // 🔒 NEW: Get authenticated user profile from protected router
  static Future<UserProfileResponse> getUserProfile() async {
    try {
      print('👤 Calling protected router: /api/user/me');
      return await _apiService.getUserProfile();
    } catch (e) {
      print('❌ Failed to fetch user profile: $e');
      throw Exception('Failed to fetch user profile: $e');
    }
  }

  // Méthode pour authentifier l'utilisateur
  static Future<String> authenticate(String publicToken, String deviceId) async {
    try {
      final request = AuthRequest(publicToken: publicToken, deviceId: deviceId);
      final response = await _apiService.authenticate(request);
      return response.privateKey;
    } catch (e) {
      throw Exception('Erreur d\'authentification: $e');
    }
  }

  // Méthode pour révoquer la clé
  static Future<void> revokeKey(String publicToken, String deviceId) async {
    try {
      final request = RevokeRequest(publicToken: publicToken, deviceId: deviceId);
      await _apiService.revokeKey(request);
    } catch (e) {
      throw Exception('Erreur lors de la révocation: $e');
    }
  }

  // Méthode pour signaler un faux positif
  static Future<void> reportFalsePositive(String alertId, String publicToken, String reason) async {
    try {
      final request = FalsePositiveRequest(
        alertId: alertId,
        publicToken: publicToken,
        reason: reason,
      );
      await _apiService.reportFalsePositive(request);
    } catch (e) {
      throw Exception('Erreur lors du signalement: $e');
    }
  }

  // Méthode pour récupérer les services de santé
  static Future<List<HealthService>> getHealthServices(double latitude, double longitude, double radius) async {
    try {
      return await _apiService.getHealthServices(latitude, longitude, radius);
    } catch (e) {
      throw Exception('Erreur lors de la récupération des services: $e');
    }
  }

  // Méthode pour supprimer l'historique
  static Future<void> deleteHistory(String publicToken) async {
    try {
      await _apiService.deleteHistory(publicToken);
    } catch (e) {
      throw Exception('Erreur lors de la suppression de l\'historique: $e');
    }
  }
}