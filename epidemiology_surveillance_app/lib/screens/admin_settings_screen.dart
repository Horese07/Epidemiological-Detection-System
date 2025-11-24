import 'package:flutter/material.dart';
import '../services/security_service.dart';
import 'qr_scan_screen.dart';

class AdminSettingsScreen extends StatelessWidget {
  final String adminId;
  final String adminName;

  const AdminSettingsScreen({
    super.key,
    required this.adminId,
    required this.adminName,
  });

  Future<void> _handleReauthenticate(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouvelle authentification'),
        content: const Text(
          'Vous allez être redirigé vers l’écran de scan pour rescanner votre QR code admin. '
          'Toutes les sessions actuelles seront fermées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await SecurityService.clearAllAuth();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const QRScanScreen()),
      (route) => false,
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    await SecurityService.clearAllAuth();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Vous êtes déconnecté.')),
    );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const QRScanScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres administrateur'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.badge),
              title: Text(adminName),
              subtitle: Text('ID: $adminId'),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.qr_code_scanner),
                  title: const Text('Rescanner mon QR Admin'),
                  subtitle: const Text(
                    'Nettoie la session actuelle et relance la procédure d’authentification.',
                  ),
                  onTap: () => _handleReauthenticate(context),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.restart_alt),
                  title: const Text('Réinstaller mon QR'),
                  subtitle: const Text(
                    'Utilisez cette option si votre QR code a été réémis par le backend.',
                  ),
                  onTap: () => _handleReauthenticate(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Déconnexion complète'),
                  subtitle: const Text(
                    'Ferme la session en cours et revient à l’écran de connexion.',
                  ),
                  onTap: () => _handleLogout(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Colors.orange[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Support technique',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'En cas de perte définitive du QR code, contactez l’équipe de sécurité pour '
                    'générer un nouveau code et mettez à jour le fichier admin_db.json.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

