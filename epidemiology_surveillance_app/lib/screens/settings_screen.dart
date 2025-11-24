import 'package:flutter/material.dart';
import '../services/security_service.dart';
import '../services/api_service.dart';
import '../services/mqtt_service.dart';
import '../services/notification_service.dart';
import 'qr_scan_screen.dart';
import 'my_qr_code_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  String? _publicToken;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    _publicToken = await SecurityService.getPublicToken();
    final notificationsEnabled =
        await NotificationService.areNotificationsEnabled();

    setState(() {
      _notificationsEnabled = notificationsEnabled;
    });
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() {
      _notificationsEnabled = value;
    });

    if (value) {
      await NotificationService.requestPermission();
    } else {
      await NotificationService.openNotificationSettings();
    }
  }

  Future<void> _revokeKey() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Régénérer la clé'),
        content: const Text(
          'Cette action supprimera votre clé actuelle et vous devrez scanner à nouveau votre bracelet. Êtes-vous sûr?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (confirmed == true && _publicToken != null) {
      try {
        final deviceId = SecurityService.generateDeviceId();
        
        // Essayer de révoquer le token côté serveur
        // Le token JWT sera automatiquement ajouté par l'intercepteur Dio
        try {
          await ApiClient.revokeKey(_publicToken!, deviceId);
          print('✅ Clé révoquée côté serveur');
        } catch (e) {
          print('⚠️ Erreur lors de la révocation côté serveur: $e');
          // Continuer quand même avec le nettoyage local
        }

        // Nettoyer les données locales
        await SecurityService.clearAllAuth();
        MQTTService.disconnect();

        // Naviguer vers l'écran de scan
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const QRScanScreen(),
            ),
          );
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Clé révoquée avec succès. Veuillez scanner à nouveau votre bracelet.'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        print('❌ Erreur lors de la révocation: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur lors de la révocation: $e'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'historique'),
        content: const Text(
          'Cette action supprimera définitivement votre historique de données. Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true && _publicToken != null) {
      try {
        await ApiClient.deleteHistory(_publicToken!);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Historique supprimé avec succès')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de la suppression')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Notifications
            _buildSectionTitle('Notifications'),
            _buildNotificationsCard(),
            const SizedBox(height: 20),

            // Section Sécurité
            _buildSectionTitle('Sécurité'),
            _buildSecurityCard(),
            const SizedBox(height: 20),

            // Section À propos
            _buildSectionTitle('À propos'),
            _buildAboutCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Widget _buildNotificationsCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Notifications activées'),
              value: _notificationsEnabled,
              onChanged: _toggleNotifications,
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Sons de notification'),
              subtitle: const Text('Jouer un son pour les alertes importantes'),
              value: _soundEnabled,
              onChanged: (value) {
                setState(() {
                  _soundEnabled = value;
                });
              },
            ),
            ListTile(
              title: const Text('Paramètres de notification'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                NotificationService.openNotificationSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              title: const Text('Afficher mon QR Code'),
              subtitle: const Text('Montrer votre code QR pour l\'admin'),
              leading: const Icon(Icons.qr_code_2, color: Colors.blue),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MyQRCodeScreen(),
                  ),
                );
              },
            ),
            const Divider(),
            ListTile(
              title: const Text('Régénérer ma clé'),
              subtitle: const Text('Scanner à nouveau votre bracelet'),
              trailing: const Icon(Icons.refresh),
              onTap: _revokeKey,
            ),
            const Divider(),
            ListTile(
              title: const Text('Supprimer mon historique'),
              subtitle: const Text('Effacer toutes mes données locales'),
              trailing: const Icon(Icons.delete, color: Colors.red),
              onTap: _deleteHistory,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const ListTile(
              title: Text('Version'),
              subtitle: Text('1.0.0'),
            ),
            const Divider(),
            ListTile(
              title: const Text('Conditions d\'utilisation'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                // Ouvrir les conditions d'utilisation
              },
            ),
            const Divider(),
            ListTile(
              title: const Text('Signaler un problème'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                // Ouvrir le formulaire de signalement
              },
            ),
          ],
        ),
      ),
    );
  }
}
