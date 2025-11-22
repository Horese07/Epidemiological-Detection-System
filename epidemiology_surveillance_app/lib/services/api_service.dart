import 'dart:convert';
import 'package:dio/dio.dart';
import '../models/health_service.dart';
import './security_service.dart';
import './config_service.dart';

// 🔓 PUBLIC: Bracelet QR Scan Response
class ScanResponse {
  final String auth;
  final String sessionToken;
  final Map<String, dynamic> userData;

  ScanResponse({
    required this.auth,
    required this.sessionToken,
    required this.userData,
  });

  factory ScanResponse.fromJson(Map<String, dynamic> json) => ScanResponse(
    auth: json['auth'] as String? ?? 'success',
    sessionToken: json['session_token'] as String,
    userData: json['contact_data'] as Map<String, dynamic>? ?? {},
  );

  Map<String, dynamic> toJson() => {
    'auth': auth,
    'session_token': sessionToken,
    'contact_data': userData,
  };
}

// 🔒 PROTECTED: User Profile Response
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

  factory UserProfileResponse.fromJson(Map<String, dynamic> json) => UserProfileResponse(
    braceletId: json['bracelet_id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    university: json['university'] as String?,
    department: json['department'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'bracelet_id': braceletId,
    'name': name,
    'email': email,
    'university': university,
    'department': department,
  };
}

class AuthRequest {
  final String publicToken;
  final String deviceId;

  AuthRequest({
    required this.publicToken,
    required this.deviceId,
  });

  factory AuthRequest.fromJson(Map<String, dynamic> json) => AuthRequest(
    publicToken: json['public_token'] as String,
    deviceId: json['device_id'] as String,
  );

  Map<String, dynamic> toJson() => {
    'public_token': publicToken,
    'device_id': deviceId,
  };
}

class AuthResponse {
  final String privateKey;
  final String publicKey;
  final String serverPublicKey;

  AuthResponse({
    required this.privateKey,
    required this.publicKey,
    required this.serverPublicKey,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
    privateKey: json['private_key'] as String,
    publicKey: json['public_key'] as String,
    serverPublicKey: json['server_public_key'] as String,
  );

  Map<String, dynamic> toJson() => {
    'private_key': privateKey,
    'public_key': publicKey,
    'server_public_key': serverPublicKey,
  };
}

class RevokeRequest {
  final String publicToken;
  final String deviceId;

  RevokeRequest({
    required this.publicToken,
    required this.deviceId,
  });

  factory RevokeRequest.fromJson(Map<String, dynamic> json) => RevokeRequest(
    publicToken: json['public_token'] as String,
    deviceId: json['device_id'] as String,
  );

  Map<String, dynamic> toJson() => {
    'public_token': publicToken,
    'device_id': deviceId,
  };
}

class FalsePositiveRequest {
  final String alertId;
  final String publicToken;
  final String reason;

  FalsePositiveRequest({
    required this.alertId,
    required this.publicToken,
    required this.reason,
  });

  factory FalsePositiveRequest.fromJson(Map<String, dynamic> json) => FalsePositiveRequest(
    alertId: json['alert_id'] as String,
    publicToken: json['public_token'] as String,
    reason: json['reason'] as String,
  );

  Map<String, dynamic> toJson() => {
    'alert_id': alertId,
    'public_token': publicToken,
    'reason': reason,
  };
}

class ApiClient {
  static final Dio _dio = Dio();
  static late String _baseUrl;

  static void initialize() {
    // Base URL is loaded from ConfigService (config.env file)
    _baseUrl = ConfigService.getBaseUrl();
    
    _dio.options.baseUrl = _baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
    
    // Interceptor for authentication headers
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        options.headers['Content-Type'] = 'application/json';
        options.headers['Accept'] = 'application/json';
        
        // 🔐 Add JWT Bearer token if available
        final token = await SecurityService.getSessionToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
          print('🔑 JWT Token added to request');
        }
        
        handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) {
          print('❌ Unauthorized (401) - Token may be expired');
        }
        handler.next(error);
      },
    ));
  }

  // 🔓 PUBLIC: Scan QR code with POST request
  static Future<ScanResponse> scanQRCode(String qrData) async {
    try {
      print('🚀 POST /api/bracelet/scan');
      final response = await _dio.post(
        '/api/bracelet/scan',
        data: {'qr': qrData},
      );
      
      if (response.statusCode == 200) {
        print('✅ Backend response received');
        return ScanResponse.fromJson(response.data);
      } else {
        throw Exception('Unexpected status: ${response.statusCode}');
      }
    } on DioException catch (e) {
      print('❌ QR Scan failed: ${e.message}');
      throw Exception('QR Scan failed: ${e.message}');
    }
  }

  // 🔒 PROTECTED: Get user profile
  static Future<UserProfileResponse> getUserProfile() async {
    try {
      print('👤 GET /api/user/me');
      final response = await _dio.get('/api/user/me');
      return UserProfileResponse.fromJson(response.data);
    } on DioException catch (e) {
      print('❌ Failed to fetch user profile: ${e.message}');
      throw Exception('Failed to fetch user profile: ${e.message}');
    }
  }

  // Authenticate
  static Future<String> authenticate(String publicToken, String deviceId) async {
    try {
      final request = AuthRequest(publicToken: publicToken, deviceId: deviceId);
      final response = await _dio.post('/api/v1/auth', data: request.toJson());
      final authResponse = AuthResponse.fromJson(response.data);
      return authResponse.privateKey;
    } on DioException catch (e) {
      throw Exception('Authentication error: ${e.message}');
    }
  }

  // Revoke key
  static Future<void> revokeKey(String publicToken, String deviceId) async {
    try {
      final request = RevokeRequest(publicToken: publicToken, deviceId: deviceId);
      await _dio.post('/api/v1/revoke', data: request.toJson());
    } on DioException catch (e) {
      throw Exception('Revocation error: ${e.message}');
    }
  }

  // Report false positive
  static Future<void> reportFalsePositive(String alertId, String publicToken, String reason) async {
    try {
      final request = FalsePositiveRequest(
        alertId: alertId,
        publicToken: publicToken,
        reason: reason,
      );
      await _dio.post('/api/v1/false-positive', data: request.toJson());
    } on DioException catch (e) {
      throw Exception('Report error: ${e.message}');
    }
  }

  // Get health services
  static Future<List<HealthService>> getHealthServices(double latitude, double longitude, double radius) async {
    try {
      final response = await _dio.get(
        '/api/v1/health-services',
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'radius': radius,
        },
      );
      return (response.data as List).map((e) => HealthService.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw Exception('Failed to fetch health services: ${e.message}');
    }
  }

  // Delete history
  static Future<void> deleteHistory(String publicToken) async {
    try {
      await _dio.delete(
        '/api/v1/history',
        queryParameters: {'token': publicToken},
      );
    } on DioException catch (e) {
      throw Exception('Delete history error: ${e.message}');
    }
  }
}