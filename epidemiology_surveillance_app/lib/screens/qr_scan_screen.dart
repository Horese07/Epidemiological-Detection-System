import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/security_service.dart';
import '../services/api_service.dart';
import 'dashboard_screen.dart';

class QRScanScreen extends StatefulWidget {
  const QRScanScreen({Key? key}) : super(key: key);

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  late MobileScannerController controller;
  bool isScanning = false;
  bool isProcessing = false;

  @override
  void initState() {
    super.initState();
    controller = MobileScannerController();
    _checkCameraPermission();
  }

  Future<void> _checkCameraPermission() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
      if (!status.isGranted) {
        _showPermissionDialog();
      }
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission caméra requise'),
        content: const Text('L\'application a besoin d\'accéder à la caméra pour scanner le QR code de votre bracelet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Paramètres'),
          ),
        ],
      ),
    );
  }

  void _handleBarcode(BarcodeCapture barcodes) {
    if (isScanning || isProcessing) return;
    
    for (final barcode in barcodes.barcodes) {
      if (barcode.rawValue != null) {
        _processQRCode(barcode.rawValue);
        break;
      }
    }
  }

  Future<void> _processQRCode(String? qrData) async {
    if (qrData == null || isProcessing) return;
    
    setState(() {
      isProcessing = true;
      isScanning = true;
    });

    try {
      print('✔ Step A — Scan QR using Flutter');
      
      // 🔹 Debug: Show raw QR (first 100 chars)
      final displayLength = qrData.length > 100 ? 100 : qrData.length;
      print('📱 Raw QR scanned (first $displayLength chars): ${qrData.substring(0, displayLength)}...');
      
      // 🔹 Debug: Clean QR string (remove whitespace, line breaks)
      final cleanedQr = qrData.replaceAll('\n', '').replaceAll('\r', '').trim();
      print('🔍 Cleaned QR: ${cleanedQr.substring(0, displayLength > cleanedQr.length ? cleanedQr.length : displayLength)}...');
      
      // 🔹 Debug: Show QR length for sanity check
      print('🔢 Raw QR length: ${qrData.length}');
      print('🔢 Cleaned QR length: ${cleanedQr.length}');
      
      // ✔ Step B — Send QR to the FastAPI scanner
      await _authenticateByQR(cleanedQr);
      
    } catch (e) {
      print('❌ QR Login error: $e');
      if (mounted) {
        _showErrorDialog(
          'Authentication Error',
          'Failed to authenticate:\n$e\n\nBackend: http://10.102.1.254:8080',
        );
      }
    } finally {
      setState(() {
        isProcessing = false;
        isScanning = false;
      });
    }
  }

  /// ✔ Step B — Send QR to the FastAPI scanner via POST
  /// Calls POST /api/bracelet/scan endpoint
  /// Backend Response:
  /// {
  ///   "auth": "success",
  ///   "contact_data": {...},
  ///   "session_token": "eyJhbGc...",
  ///   "refresh_token": "eyJhbGc...",
  ///   "token_type": "Bearer",
  ///   "expires_in": 900,
  ///   "refresh_expires_in": 604800,
  ///   "timestamp": "2025-11-21T..."
  /// }
  Future<void> _authenticateByQR(String encryptedQr) async {
    try {
      print('✔ Step B — Send QR to the FastAPI scanner');
      print('🚀 Calling backend router: POST /api/bracelet/scan');
      
      // Call the ApiClient to scan QR code
      final response = await ApiClient.scanQRCode(encryptedQr);
      
      print('✅ Backend response received');
      print('📦 Response: auth=${response.auth}, token=${response.sessionToken.substring(0, 20)}...');

      // Extract contact data from backend response
      final contactData = response.userData;
      if (contactData.isEmpty) {
        throw Exception("No contact_data in response");
      }

      // Get bracelet ID from contact data (from_hash or bracelet_id)
      final braceletId = contactData['from_hash'] ?? 
                        contactData['bracelet_id'] ?? 
                        contactData['contact_id']?.toString() ?? 
                        'unknown';
      
      print('👤 Contact Data: $contactData');
      print('🆔 Bracelet ID: $braceletId');

      // 🔐 Save tokens to secure storage
      print('💾 Saving authentication tokens...');
      await SecurityService.storeSessionToken(response.sessionToken);
      print('✅ Session token saved');

      // Save bracelet ID locally
      print('💾 Saving bracelet ID...');
      await SecurityService.storeBraceletId(braceletId);
      print('✅ Bracelet ID saved: $braceletId');

      // Navigate to dashboard with contact data
      print('🚀 Navigating to Dashboard...');
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardScreen(
              publicToken: response.sessionToken,
              deviceId: braceletId,
            ),
          ),
        );
        print('✅ Dashboard navigation initiated');
      }

    } on Exception catch (e) {
      print("❌ QR Scan failed: $e");
      print("❌ Error type: ${e.runtimeType}");
      print("❌ Full error: ${e.toString()}");
      
      // Show user-friendly error message
      String userMessage = 'Unknown error occurred';
      if (e.toString().contains('404')) {
        userMessage = 'Contact not found in database.\nPlease verify the QR code.';
      } else if (e.toString().contains('Invalid')) {
        userMessage = 'Invalid or corrupted QR code.\nPlease try again.';
      } else if (e.toString().contains('Connection')) {
        userMessage = 'Connection error.\nPlease check your internet and backend server.';
      } else {
        userMessage = e.toString();
      }
      
      if (mounted) {
        _showErrorDialog(
          'Authentication Error',
          userMessage,
        );
      }
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Restart scanning
              controller.start();
            },
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner votre bracelet'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _handleBarcode,
          ),
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isProcessing)
                      const CircularProgressIndicator(color: Colors.white)
                    else
                      const Icon(
                        Icons.qr_code_scanner,
                        size: 48,
                        color: Colors.white,
                      ),
                    const SizedBox(height: 16),
                    Text(
                      isProcessing
                          ? 'Connexion en cours...'
                          : 'Scannez le QR code de votre bracelet',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isProcessing
                          ? 'Veuillez patienter...'
                          : 'Placez le QR code dans le cadre',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}