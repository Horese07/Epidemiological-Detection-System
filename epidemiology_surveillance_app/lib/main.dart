import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'services/security_service.dart';
import 'screens/qr_scan_screen.dart';
import 'screens/dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ApiClient.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EpiTrack',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2196F3),
          primary: const Color(0xFF2196F3),
          secondary: const Color(0xFF03DAC6),
        ),
        useMaterial3: true,
        fontFamily: 'Inter',
      ),
      home: const AuthWrapper(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isCheckingAuth = true;
  bool _isAuthenticated = false;
  // 🔧 MODE DEVELOPPEMENT: Activer pour tester sans scan QR
  static const bool _devModeBypass =
      false; // Mettre à true pour bypass (mode démo), false pour demander le scan

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    final isAuthenticated = await SecurityService.isAuthenticated();

    setState(() {
      // En mode dev, on bypass l'authentification pour tester
      _isAuthenticated = _devModeBypass || isAuthenticated;
      _isCheckingAuth = false;
    });

    // En mode dev, simuler les données d'authentification
    if (_devModeBypass && !isAuthenticated) {
      await _simulateDevAuth();
    }
  }

  Future<void> _simulateDevAuth() async {
    // Simuler l'authentification en mode dev
    await SecurityService.storeBraceletId('DEV_USER_123');
    await SecurityService.storePublicToken('DEV_TOKEN');
    await SecurityService.storePrivateKey('dev_private_key_for_testing');
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAuth) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Show QR Scan Screen if NOT authenticated
    return _isAuthenticated
        ? const DashboardScreen(
            publicToken: 'DEV_USER_123',
            deviceId: 'DEV_DEVICE_ID',
          )
        : const QRScanScreen(); // ← QR SCAN SCREEN (DEFAULT)
  }
}
