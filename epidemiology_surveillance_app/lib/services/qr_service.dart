import 'dart:convert';
import '../services/security_service.dart';

/// Service pour générer le QR code de l'utilisateur connecté
/// Le QR code contient le from_hash (bracelet ID) pour que l'admin puisse scanner
/// et obtenir tous les contacts réels du patient
class QRService {
  /// Génère un QR code avec le from_hash de l'utilisateur
  /// Format simple: juste le from_hash pour faciliter le scan admin
  /// L'admin peut scanner ce code et appeler /api/bracelet/contacts/{from_hash}
  static Future<String?> generateUserQRCode() async {
    try {
      // Récupérer le bracelet ID (from_hash) de l'utilisateur connecté
      final braceletId = await SecurityService.getBraceletId();
      
      if (braceletId == null || braceletId.isEmpty) {
        print('❌ No bracelet ID found for user');
        return null;
      }
      
      // Pour faciliter le scan admin, on utilise le format simple : juste le from_hash
      // L'admin scannerait ce code et l'utiliserait pour appeler l'endpoint
      // GET /api/bracelet/contacts/{from_hash}
      
      // Cependant, pour être compatible avec le système existant qui attend
      // un format chiffré, on peut aussi générer un QR code avec le format complet
      
      return braceletId;
      
    } catch (e) {
      print('❌ Error generating user QR code: $e');
      return null;
    }
  }
  
  /// Génère un QR code au format compatible avec /api/bracelet/scan
  /// Contient les données au format JSON (sans chiffrement pour simplifier)
  /// Le backend peut l'accepter ou l'admin peut extraire le from_hash directement
  static Future<String?> generateFullQRCode() async {
    try {
      final braceletId = await SecurityService.getBraceletId();
      final publicToken = await SecurityService.getPublicToken();
      
      if (braceletId == null || braceletId.isEmpty) {
        return null;
      }
      
      // Créer le payload au même format que lors du scan initial
      final payload = {
        'contact_id': publicToken ?? DateTime.now().millisecondsSinceEpoch.toString(),
        'from_hash': braceletId,
        'to_hash': braceletId,
        'distance_meters': '0.0',
        'pos_id': 'USER',
        'detected_at': DateTime.now().toIso8601String(),
      };
      
      return json.encode(payload);
      
    } catch (e) {
      print('❌ Error generating full QR code: $e');
      return null;
    }
  }
}

