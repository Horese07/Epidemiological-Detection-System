import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecurityService {
  static const _storage = FlutterSecureStorage();
  static const _privateKeyStorageKey = 'private_key';
  static const _publicTokenStorageKey = 'public_token';

  // Générer un token public à partir de la clé privée
  static String generatePublicToken(String privateKey) {
    final bytes = utf8.encode(privateKey);
    final digest = crypto.sha256.convert(bytes);
    return digest.toString().substring(0, 8);
  }

  // Stocker la clé privée de manière sécurisée
  static Future<void> storePrivateKey(String privateKey) async {
    await _storage.write(key: _privateKeyStorageKey, value: privateKey);
  }

  // Récupérer la clé privée
  static Future<String?> getPrivateKey() async {
    return await _storage.read(key: _privateKeyStorageKey);
  }

  // Stocker le token public
  static Future<void> storePublicToken(String publicToken) async {
    await _storage.write(key: _publicTokenStorageKey, value: publicToken);
  }

  // Récupérer le token public
  static Future<String?> getPublicToken() async {
    return await _storage.read(key: _publicTokenStorageKey);
  }

  // Effacer toutes les données sécurisées
  static Future<void> clearAll() async {
    await _storage.delete(key: _privateKeyStorageKey);
    await _storage.delete(key: _publicTokenStorageKey);
  }

  // Chiffrer des données avec AES-256-GCM
  static Future<Map<String, String>> encryptData(String data, String privateKey) async {
    try {
      final algorithm = AesGcm.with256bits();
      final secretKey = await _deriveKey(privateKey);
      final nonce = algorithm.newNonce();
      
      final secretBox = await algorithm.encrypt(
        utf8.encode(data),
        secretKey: secretKey,
        nonce: nonce,
      );

      return {
        'iv': base64.encode(nonce),
        'ct': base64.encode(secretBox.cipherText),
        'ts': base64.encode(secretBox.mac.bytes),
      };
    } catch (e) {
      throw Exception('Erreur de chiffrement: $e');
    }
  }

  // Déchiffrer des données avec AES-256-GCM
  static Future<String> decryptData(Map<String, String> encryptedData, String privateKey) async {
    try {
      final algorithm = AesGcm.with256bits();
      final secretKey = await _deriveKey(privateKey);
      
      final nonce = base64.decode(encryptedData['iv']!);
      final cipherText = base64.decode(encryptedData['ct']!);
      final mac = base64.decode(encryptedData['ts']!);
      
      final secretBox = SecretBox(cipherText, nonce: nonce, mac: Mac(mac));
      
      final decryptedData = await algorithm.decrypt(
        secretBox,
        secretKey: secretKey,
      );
      
      return utf8.decode(decryptedData);
    } catch (e) {
      throw Exception('Erreur de déchiffrement: $e');
    }
  }

  // Dériver une clé secrète à partir de la clé privée
  static Future<SecretKey> _deriveKey(String privateKey) async {
    final algorithm = Hkdf(
      hmac: Hmac.sha256(),
      outputLength: 32,
    );
    
    final secretKey = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(privateKey)),
      nonce: utf8.encode('epidemiology_surveillance_salt'),
    );
    
    return secretKey;
  }

  // Générer un device ID unique
  static String generateDeviceId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final random = DateTime.now().microsecondsSinceEpoch.toString();
    final bytes = utf8.encode('$timestamp$random');
    final digest = crypto.sha256.convert(bytes);
    return digest.toString().substring(0, 16);
  }

  // Vérifier si l'utilisateur est authentifié
  static Future<bool> isAuthenticated() async {
    final privateKey = await getPrivateKey();
    final publicToken = await getPublicToken();
    return privateKey != null && publicToken != null;
  }
}