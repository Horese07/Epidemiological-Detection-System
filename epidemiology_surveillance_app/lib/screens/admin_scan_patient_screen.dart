import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import 'admin_contacts_screen.dart';

/// Écran de scan QR code patient pour l'admin
class AdminScanPatientScreen extends StatefulWidget {
  final String adminId;

  const AdminScanPatientScreen({super.key, required this.adminId});

  @override
  State<AdminScanPatientScreen> createState() => _AdminScanPatientScreenState();
}

class _AdminScanPatientScreenState extends State<AdminScanPatientScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isScanning = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _scanPatientQR(String qrData) async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
    });

    try {
      print(
          '🔍 Scanning patient QR code: ${qrData.substring(0, qrData.length > 50 ? 50 : qrData.length)}...');

      final data = await _fetchPatientContacts(qrData);

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminContactsScreen(
              adminId: widget.adminId,
              postgresData: data,
              patientMac: data['uuid_from'] ?? data['mac_from'] ?? qrData,
            ),
          ),
        );
      }
    } catch (e) {
      print('❌ Error scanning patient QR: $e');
      if (mounted) {
        String message;
        if (e is DioException) {
          final detailPayload = e.response?.data;
          String? backendDetail;
          if (detailPayload is Map<String, dynamic>) {
            backendDetail = detailPayload['detail']?.toString();
          } else if (detailPayload is String) {
            backendDetail = detailPayload;
          }
          message = backendDetail?.isNotEmpty == true
              ? backendDetail!
              : "Erreur réseau (${e.response?.statusCode ?? 'N/A'})";
        } else {
          message = e.toString();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isScanning = false;
      });
    }
  }

  Future<Map<String, dynamic>> _fetchPatientContacts(String qrData) async {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.getApiBaseUrl(isIOS: false),
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );

    try {
      final response = await dio.get(
        '/api/admin/contacts/patient',
        queryParameters: {'identifier': qrData},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      // Si l'endpoint query renvoie 404, retenter avec le path parameter encodé
      if (e.response?.statusCode == 404) {
        final encoded = Uri.encodeComponent(qrData);
        final fallbackResponse = await dio.get(
          '/api/admin/contacts/patient/$encoded',
        );
        return fallbackResponse.data as Map<String, dynamic>;
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Scanner
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null) {
                  _scanPatientQR(barcode.rawValue!);
                  break;
                }
              }
            },
          ),

          // Overlay avec instructions
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              color: Colors.black54,
              child: const Column(
                children: [
                  Text(
                    'Scanner le QR Code du Patient',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Pointez la caméra vers le QR code du patient',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),

          // Indicateur de scan
          if (_isScanning)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 16),
                      Text(
                        'Traitement en cours...',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
