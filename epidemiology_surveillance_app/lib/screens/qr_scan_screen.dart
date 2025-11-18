import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/security_service.dart';
import '../services/api_service.dart';
import '../services/mqtt_service.dart';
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
      // Extraire le token public du QR code (8 premiers caractères)
      final publicToken = qrData.trim();
      if (publicToken.length < 8) {
        throw Exception('QR code invalide');
      }

      // Générer un device ID unique
      final deviceId = SecurityService.generateDeviceId();
      
      // Appeler l'API pour récupérer la clé privée
      final privateKey = await ApiClient.authenticate(publicToken, deviceId);
      
      // Stocker les informations de manière sécurisée
      await SecurityService.storePrivateKey(privateKey);
      await SecurityService.storePublicToken(publicToken);
      
      // Initialiser la connexion MQTT
      await MQTTService.initialize();
      await MQTTService.subscribeToTopics(publicToken);
      
      // Naviguer vers le tableau de bord
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardScreen(
              publicToken: publicToken,
              deviceId: deviceId,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog('Erreur', 'Impossible de connecter le bracelet. Veuillez réessayer.');
      }
    } finally {
      setState(() {
        isProcessing = false;
        isScanning = false;
      });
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
              // Redémarrer le scan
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