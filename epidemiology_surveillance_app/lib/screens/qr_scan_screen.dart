import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../utils/js_qr_helper_stub.dart'
    if (dart.library.html) '../utils/js_qr_helper_web.dart';
import '../services/security_service.dart';
import '../config/app_config.dart';
import 'dashboard_screen.dart';
import 'admin_dashboard_dynamic.dart';

class QRScanScreen extends StatefulWidget {
  const QRScanScreen({super.key});

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  late MobileScannerController controller;
  bool isScanning = false;
  bool isProcessing = false;
  final ImagePicker _imagePicker = ImagePicker();
  bool _useCamera = true; // true = caméra, false = import image

  @override
  void initState() {
    super.initState();
    // Créer le controller avec autoStart désactivé pour éviter les conflits
    // Sur Web, le scanner mobile n'est pas supporté, donc on ne l'initialise pas
    if (!kIsWeb) {
      controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        facing: CameraFacing.back,
        autoStart: false, // Désactiver autoStart pour contrôler manuellement
      );
      _checkCameraPermission().then((_) {
        // Attendre un peu avant de démarrer pour laisser le controller s'initialiser
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && _useCamera) {
            _startScanner();
          }
        });
      });
    } else {
      // Sur Web, créer un controller factice (ne sera pas utilisé)
      controller = MobileScannerController();
      setState(() {
        isScanning = false; // Sur Web, on utilise jsQR pour l'import d'image
      });
    }
  }

  Future<void> _startScanner() async {
    // Sur Web, le scanner mobile n'est pas supporté
    if (kIsWeb) {
      print('ℹ️ Scanner mobile non supporté sur Web');
      return;
    }

    if (isScanning) {
      print('ℹ️ Scanner déjà actif');
      return;
    }

    try {
      // Attendre que le controller soit prêt
      await Future.delayed(const Duration(milliseconds: 300));
      await controller.start();
      setState(() {
        isScanning = true;
      });
      print('✅ Scanner démarré');
    } catch (e) {
      print('❌ Erreur lors du démarrage du scanner: $e');
      setState(() {
        isScanning = false;
      });
      if (mounted) {
        _showErrorDialog(
          'Erreur Scanner',
          'Impossible de démarrer le scanner:\n$e\n\nVérifiez que la caméra est disponible et que les permissions sont accordées.',
        );
      }
    }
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
        content: const Text(
            'L\'application a besoin d\'accéder à la caméra pour scanner le QR code de votre bracelet.'),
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
    // Ne pas traiter si déjà en cours de traitement
    if (isProcessing) {
      print('⏸️ Scan ignoré: traitement en cours');
      return;
    }

    // Ne pas traiter si pas de barcodes
    if (barcodes.barcodes.isEmpty) {
      return;
    }

    for (final barcode in barcodes.barcodes) {
      if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty) {
        print('📱 QR code détecté par la caméra');
        // Arrêter temporairement le scanner pendant le traitement
        controller.stop();
        setState(() {
          isScanning = false;
        });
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
      print(
          '📱 Raw QR scanned (first $displayLength chars): ${qrData.substring(0, displayLength)}...');

      // 🔹 Debug: Clean QR string (remove whitespace, line breaks)
      final cleanedQr = qrData.replaceAll('\n', '').replaceAll('\r', '').trim();
      print(
          '🔍 Cleaned QR: ${cleanedQr.substring(0, displayLength > cleanedQr.length ? cleanedQr.length : displayLength)}...');

      // 🔹 Debug: Show QR length for sanity check
      print('🔢 Raw QR length: ${qrData.length}');
      print('🔢 Cleaned QR length: ${cleanedQr.length}');

      // ✔ Step B — Send QR to the FastAPI scanner
      await _authenticateByQR(cleanedQr);
    } catch (e) {
      print('❌ QR Login error: $e');
      if (mounted) {
        setState(() {
          isProcessing = false;
          isScanning = false;
        });
        _showErrorDialog(
          'Authentication Error',
          'Failed to authenticate:\n$e\n\nBackend: http://localhost:8000',
        );
      }
    } finally {
      // S'assurer que le loading s'arrête même si une exception est levée
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
        // Redémarrer le scanner si on est en mode caméra et qu'il n'est pas actif
        if (_useCamera && !isScanning) {
          _startScanner();
        }
      }
    }
  }

  /// Importer et analyser une image QR code depuis la galerie
  Future<void> _importImageQR() async {
    try {
      setState(() {
        isProcessing = true;
      });

      // Sélectionner une image depuis la galerie
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );

      if (image == null) {
        setState(() {
          isProcessing = false;
        });
        return;
      }

      print('📷 Image sélectionnée');

      String? qrData;

      if (kIsWeb) {
        // Sur Web, utiliser jsQR via JavaScript interop pour scanner le QR code
        final Uint8List imageBytes = await image.readAsBytes();
        print('📦 Image chargée sur Web (${imageBytes.length} bytes)');

        try {
          // Décoder l'image
          final img.Image? decodedImage = img.decodeImage(imageBytes);
          if (decodedImage == null) {
            throw Exception('Impossible de décoder l\'image');
          }

          print('📐 Dimensions: ${decodedImage.width}x${decodedImage.height}');

          // Convertir l'image en format RGBA pour jsQR
          final width = decodedImage.width;
          final height = decodedImage.height;
          final Uint8List rgbaData = Uint8List(width * height * 4);

          // Copier les données de l'image dans le format RGBA
          for (int y = 0; y < height; y++) {
            for (int x = 0; x < width; x++) {
              final pixel = decodedImage.getPixel(x, y);
              final index = (y * width + x) * 4;
              rgbaData[index] = pixel.r.toInt(); // R
              rgbaData[index + 1] = pixel.g.toInt(); // G
              rgbaData[index + 2] = pixel.b.toInt(); // B
              rgbaData[index + 3] = pixel.a.toInt(); // A
            }
          }

          print('🔍 Analyse du QR code avec jsQR...');

          // Appeler jsQR via JavaScript interop
          final qrResult = scanQrCodeWithJs(rgbaData, width, height);

          if (qrResult != null && qrResult.isNotEmpty) {
            qrData = qrResult;
            print('✅ QR code détecté avec jsQR!');
          } else {
            throw Exception(
                'Aucun QR code détecté dans l\'image. Assurez-vous que l\'image contient un QR code valide.');
          }
        } catch (e) {
          print('❌ Erreur lors du scan avec jsQR: $e');
          rethrow;
        }
      } else {
        // Sur mobile, utiliser le chemin du fichier
        print('📷 Image sélectionnée: ${image.path}');

        final imageFile = File(image.path);
        if (!await imageFile.exists()) {
          throw Exception('Fichier image introuvable');
        }

        // Utiliser mobile_scanner pour analyser l'image
        final BarcodeCapture? capture =
            await controller.analyzeImage(image.path);

        if (capture == null || capture.barcodes.isEmpty) {
          throw Exception(
              'Aucun QR code détecté dans l\'image. Assurez-vous que l\'image contient un QR code valide.');
        }

        // Récupérer le premier QR code trouvé
        final barcode = capture.barcodes.first;
        qrData = barcode.rawValue;
      }

      if (qrData == null || qrData.isEmpty) {
        throw Exception('QR code vide ou invalide');
      }

      final previewLength = qrData.length > 50 ? 50 : qrData.length;
      print(
          '✅ QR code détecté dans l\'image: ${qrData.substring(0, previewLength)}...');

      // Traiter le QR code comme un scan normal
      await _processQRCode(qrData);
    } catch (e) {
      print('❌ Erreur lors de l\'import d\'image: $e');
      if (mounted) {
        _showErrorDialog(
          'Erreur d\'import',
          'Impossible d\'importer ou d\'analyser l\'image:\n$e\n\nAssurez-vous que l\'image contient un QR code valide (format PNG ou JPG).',
        );
      }
      setState(() {
        isProcessing = false;
      });
    }
  }

  /// ✔ Step B — Send QR to the FastAPI scanner
  /// Calls /api/bracelet/scan or /api/admin/verify endpoint
  Future<void> _authenticateByQR(String encryptedQr) async {
    try {
      print('✔ Step B — Send QR to the FastAPI scanner');

      // Configure Dio with proper timeout (plus courts pour éviter les blocages)
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      print('🌐 Base URL: $baseUrl');

      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10), // Réduire à 10 secondes
        receiveTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
      ));

      // D'abord, essayer de vérifier si c'est un admin
      try {
        print('🔍 Vérification admin...');
        print(
            '📤 Envoi du QR code au backend: ${encryptedQr.substring(0, 50)}...');

        final adminResponse = await dio.get(
          "/api/admin/verify",
          queryParameters: {"qr": encryptedQr},
        ).timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            throw DioException(
              requestOptions: RequestOptions(path: '/api/admin/verify'),
              error:
                  'Timeout: Le backend ne répond pas après 15 secondes. Vérifiez que le backend est démarré sur $baseUrl',
              type: DioExceptionType.connectionTimeout,
            );
          },
        );

        if (adminResponse.data["role"] == "admin") {
          print('✅ Admin détecté!');
          final adminData = adminResponse.data["admin_data"];
          final adminId = adminData["admin_id"] ?? "ADMIN_001";
          final adminName = adminData["name"] ?? "Admin";

          // Sauvegarder les données admin
          await SecurityService.storeBraceletId(adminId);
          await SecurityService.storePublicToken(
              adminResponse.data["session_token"]);

          // Naviguer vers le dashboard admin
          print('🚀 Navigation vers le dashboard admin...');
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => AdminDashboardDynamicScreen(
                  adminId: adminId,
                  adminName: adminName,
                ),
              ),
            );
            return;
          }
        }
      } catch (e) {
        // Si c'est une erreur de connexion/timeout, on re-lance l'exception pour arrêter le processus
        if (e is DioException &&
            (e.type == DioExceptionType.connectionTimeout ||
                e.type == DioExceptionType.connectionError)) {
          print(
              '❌ Erreur de connexion au backend lors de la vérification admin: $e');
          rethrow; // Re-lancer l'exception pour arrêter le processus
        }
        // Ce n'est pas un admin, continuer avec le scan normal
        print('ℹ️ Ce n\'est pas un admin, scan patient...');
      }

      // Scan normal (patient)
      print('🚀 Calling backend: /api/bracelet/scan');
      print(
          '📤 Envoi du QR code au backend: ${encryptedQr.substring(0, 50)}...');

      final response = await dio.get(
        "/api/bracelet/scan",
        queryParameters: {"qr": encryptedQr},
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw DioException(
            requestOptions: RequestOptions(path: '/api/bracelet/scan'),
            error:
                'Timeout: Le backend ne répond pas après 15 secondes. Vérifiez que le backend est démarré sur $baseUrl',
            type: DioExceptionType.connectionTimeout,
          );
        },
      );

      print('✅ Backend response received');
      print('Response: ${response.data}');

      // Extract contact data from backend response
      final contactData = response.data["contact_data"];
      if (contactData == null) {
        throw Exception("No contact_data in response");
      }

      final braceletId =
          contactData['bracelet_id'] ?? contactData['from_hash'] ?? 'unknown';

      print('👤 Contact Data: $contactData');
      print('🆔 Bracelet ID: $braceletId');

      // Save bracelet ID locally
      print('💾 Saving bracelet ID...');
      await SecurityService.storeBraceletId(braceletId);

      // Navigate to dashboard with contact data
      print('🚀 Navigating to Dashboard...');
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardScreen(
              publicToken: braceletId,
              deviceId: braceletId,
            ),
          ),
        );
        print('✅ Dashboard navigation initiated');
      }
    } catch (e) {
      print("❌ QR Login error: $e");
      print("❌ Error type: ${e.runtimeType}");
      print("❌ Full error: ${e.toString()}");

      // Arrêter le loading immédiatement
      if (mounted) {
        setState(() {
          isProcessing = false;
          isScanning = false;
        });

        String errorMessage = 'Erreur d\'authentification';
        String details = '';

        if (e is DioException) {
          if (e.type == DioExceptionType.connectionTimeout) {
            errorMessage = 'Timeout de connexion';
            details =
                'Le backend ne répond pas après 15 secondes.\n\n✅ Le QR code a été détecté avec succès !\n\n❌ Mais le backend n\'est pas accessible.\n\nVérifiez:\n1. Le backend est démarré sur http://localhost:8000\n2. Ouvrez http://localhost:8000 dans votre navigateur pour vérifier\n3. Si le backend n\'est pas démarré, exécutez:\n   cd backend\\api\\Epidemiological-Detection-System-fastapi\n   .\\start_backend.ps1';
          } else if (e.type == DioExceptionType.connectionError) {
            errorMessage = 'Erreur de connexion';
            details =
                'Impossible de se connecter au backend.\n\nVérifiez:\n1. Le backend est démarré sur http://localhost:8000\n2. Ouvrez http://localhost:8000 dans votre navigateur pour vérifier\n3. Le firewall permet les connexions sur le port 8000';
          } else if (e.response != null) {
            details =
                'Code HTTP: ${e.response?.statusCode}\nMessage: ${e.response?.statusMessage}\nErreur: ${e.message}';
          } else {
            details = 'Erreur: ${e.message}';
          }
        } else {
          details = 'Erreur: $e';
        }

        _showErrorDialog(errorMessage, details);
      }
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(message),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Redémarrer le scanner si on est en mode caméra
              if (_useCamera && !isScanning) {
                _startScanner();
              }
              // Réinitialiser l'état de traitement
              setState(() {
                isProcessing = false;
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Afficher un dialogue pour choisir le type de mode démo
  Future<void> _enterDemoMode() async {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mode Démo'),
        content: const Text('Choisissez le type de mode démo :'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _enterDemoModeAsUser();
            },
            child: const Text('Utilisateur'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _enterDemoModeAsAdmin();
            },
            child: const Text('Admin'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  /// Entrer en mode démo en tant qu'utilisateur
  Future<void> _enterDemoModeAsUser() async {
    try {
      setState(() {
        isProcessing = true;
      });

      // Simuler les données d'authentification pour le mode démo utilisateur
      final demoBraceletId =
          'DEMO_USER_${DateTime.now().millisecondsSinceEpoch}';

      print('🎭 Mode Démo Utilisateur activé');
      print('🆔 Bracelet ID (Démo): $demoBraceletId');

      // Sauvegarder les données de démo
      await SecurityService.storeBraceletId(demoBraceletId);
      await SecurityService.storePublicToken('DEMO_TOKEN');
      await SecurityService.storePrivateKey('demo_private_key_for_testing');

      // Naviguer vers le dashboard utilisateur
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => DashboardScreen(
              publicToken: demoBraceletId,
              deviceId: demoBraceletId,
            ),
          ),
        );
        print('✅ Navigation vers Dashboard Utilisateur (Mode Démo)');
      }
    } catch (e) {
      print('❌ Erreur mode démo utilisateur: $e');
      if (mounted) {
        _showErrorDialog(
          'Erreur Mode Démo',
          'Impossible d\'activer le mode démo utilisateur: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
  }

  /// Entrer en mode démo en tant qu'admin
  Future<void> _enterDemoModeAsAdmin() async {
    try {
      setState(() {
        isProcessing = true;
      });

      // Simuler les données d'authentification pour le mode démo admin
      const demoAdminId = 'ADMIN_001';
      const demoAdminName = 'Admin Démo';

      print('🎭 Mode Démo Admin activé');
      print('🆔 Admin ID (Démo): $demoAdminId');

      // Sauvegarder les données de démo admin
      await SecurityService.storeBraceletId(demoAdminId);
      await SecurityService.storePublicToken('DEMO_ADMIN_TOKEN');
      await SecurityService.storePrivateKey(
          'demo_admin_private_key_for_testing');

      // Données admin de démo
      // Naviguer vers le dashboard admin
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => AdminDashboardDynamicScreen(
              adminId: demoAdminId,
              adminName: demoAdminName,
            ),
          ),
        );
        print('✅ Navigation vers Dashboard Admin (Mode Démo)');
      }
    } catch (e) {
      print('❌ Erreur mode démo admin: $e');
      if (mounted) {
        _showErrorDialog(
          'Erreur Mode Démo Admin',
          'Impossible d\'activer le mode démo admin: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isProcessing = false;
        });
      }
    }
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
        actions: [
          // Bouton pour changer de mode (caméra ou import)
          IconButton(
            icon: Icon(_useCamera ? Icons.image : Icons.camera_alt),
            tooltip: _useCamera ? 'Importer une image' : 'Utiliser la caméra',
            onPressed: () {
              setState(() {
                _useCamera = !_useCamera;
              });
              // Si on passe en mode caméra, démarrer le scanner
              if (_useCamera && !isScanning) {
                _startScanner();
              } else if (!_useCamera && isScanning) {
                // Si on passe en mode import, arrêter le scanner
                controller.stop();
                setState(() {
                  isScanning = false;
                });
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Afficher le scanner caméra ou l'interface d'import
          if (_useCamera)
            kIsWeb
                ? _buildWebCameraView()
                : Stack(
                    children: [
                      MobileScanner(
                        controller: controller,
                        onDetect: _handleBarcode,
                      ),
                      // Indicateur si le scanner n'est pas actif
                      if (!isScanning && !isProcessing)
                        Container(
                          color: Colors.black54,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CircularProgressIndicator(),
                                const SizedBox(height: 16),
                                const Text(
                                  'Initialisation du scanner...',
                                  style: TextStyle(color: Colors.white),
                                ),
                                const SizedBox(height: 8),
                                ElevatedButton(
                                  onPressed: _startScanner,
                                  child: const Text('Réessayer'),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  )
          else
            _buildImageImportView(),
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
                      Icon(
                        _useCamera ? Icons.qr_code_scanner : Icons.image,
                        size: 48,
                        color: Colors.white,
                      ),
                    const SizedBox(height: 16),
                    Text(
                      isProcessing
                          ? 'Connexion en cours...'
                          : _useCamera
                              ? 'Scannez le QR code de votre bracelet'
                              : 'Importez une image QR code',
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
                          : _useCamera
                              ? 'Placez le QR code dans le cadre'
                              : 'Sélectionnez une image PNG contenant le QR code',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    // Bouton pour importer une image (si mode import)
                    if (!_useCamera)
                      ElevatedButton.icon(
                        onPressed: isProcessing
                            ? null
                            : () async {
                                await _importImageQR();
                              },
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Sélectionner une image'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                    // Bouton Mode Démo pour tester sans scan
                    ElevatedButton.icon(
                      onPressed: isProcessing
                          ? null
                          : () async {
                              await _enterDemoMode();
                            },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Mode Démo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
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

  /// Vue pour la caméra sur Web (qui n'est pas supportée, donc on affiche un message)
  Widget _buildWebCameraView() {
    return Container(
      color: Colors.grey[900],
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt,
              size: 120,
              color: Colors.white54,
            ),
            const SizedBox(height: 24),
            const Text(
              'Caméra non disponible sur Web',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Sur Web, veuillez utiliser l\'option "Importer une image" pour scanner un QR code depuis une image.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _useCamera = false;
                });
              },
              icon: const Icon(Icons.image),
              label: const Text('Importer une image'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vue pour l'import d'image
  Widget _buildImageImportView() {
    return Container(
      color: Colors.grey[900],
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.image,
              size: 120,
              color: Colors.white54,
            ),
            const SizedBox(height: 24),
            const Text(
              'Importez une image QR code',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Sélectionnez une image PNG contenant votre QR code bracelet depuis votre galerie',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: isProcessing
                  ? null
                  : () async {
                      await _importImageQR();
                    },
              icon: const Icon(Icons.photo_library),
              label: const Text('Choisir une image'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
