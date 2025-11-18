import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/environment.dart';
import '../models/alert.dart';
import '../services/mqtt_service.dart';
import '../services/notification_service.dart';
import '../widgets/environment_widget.dart';
import '../widgets/alerts_widget.dart';
import 'notifications_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';
import 'zone_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String publicToken;
  final String deviceId;

  const DashboardScreen({
    Key? key,
    required this.publicToken,
    required this.deviceId,
  }) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  EnvironmentData? _currentEnvironment;
  final List<Alert> _recentAlerts = [];

  @override
  void initState() {
    super.initState();
    _setupStreams();
    _initializeNotifications();
  }

  void _setupStreams() {
    // Écouter les données environnementales
    MQTTService.environmentStream.listen((environmentData) {
      setState(() {
        _currentEnvironment = environmentData;
      });
    });

    // Écouter les alertes
    MQTTService.alertStream.listen((alert) {
      setState(() {
        _recentAlerts.insert(0, alert);
        if (_recentAlerts.length > 5) {
          _recentAlerts.removeLast();
        }
      });
      
      // Afficher une notification
      NotificationService.showAlertNotification(alert);
    });
  }

  Future<void> _initializeNotifications() async {
    await NotificationService.initialize();
    await NotificationService.scheduleDailyNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildDashboardScreen(),
      const NotificationsScreen(),
      const MapScreen(),
      const ZoneScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accueil'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // Rafraîchir les données
              _refreshData();
            },
          ),
        ],
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications),
            label: 'Alertes',
          ),
          NavigationDestination(
            icon: Icon(Icons.map),
            label: 'Carte',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on),
            label: 'Zones',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Carte d'information utilisateur
          _buildUserCard(),
          const SizedBox(height: 20),
          
          // Conseil du jour
          _buildDailyTipCard(),
          const SizedBox(height: 20),
          
          // Widget environnement
          if (_currentEnvironment != null)
            EnvironmentWidget(environmentData: _currentEnvironment!)
          else
            const Center(
              child: CircularProgressIndicator(),
            ),
          const SizedBox(height: 20),
          
          // Alertes récentes
          _buildRecentAlertsCard(),
        ],
      ),
    );
  }

  Widget _buildUserCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Utilisateur connecté',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'ID: ${widget.publicToken.substring(0, 8)}',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Mode: Anonyme',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentAlertsCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Alertes récentes',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _currentIndex = 1; // Aller à l'onglet notifications
                    });
                  },
                  child: const Text('Voir tout'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_recentAlerts.isEmpty)
              Text(
                'Aucune alerte récente',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey,
                ),
              )
            else
              Column(
                children: _recentAlerts.take(3).map((alert) => 
                  AlertsWidget(alert: alert)
                ).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyTipCard() {
    return Card(
      elevation: 4,
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  size: 24,
                  color: Colors.blue.shade700,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Conseil du jour',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _getDailyTip(),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  String _getDailyTip() {
    final tips = [
      'Lavez-vous les mains régulièrement pour éviter la propagation de maladies infectieuses.',
      'Restez hydraté tout au long de la journée pour maintenir une bonne santé.',
      'Portez un masque en cas de symptômes respiratoires pour protéger les autres.',
      'Consultez un professionnel de santé si vous présentez des symptômes persistants.',
      'Évitez les lieux très fréquentés si vous êtes malade ou immunodéprimé.',
      'Maintenez une distance d\'au moins 1 mètre avec les personnes malades.',
      'Nettoyez les surfaces fréquemment touchées avec un désinfectant.',
      'Couvrez votre bouche et votre nez quand vous toussez ou éternuez.',
      'Dormez suffisamment pour renforcer votre système immunitaire.',
      'Adoptez une alimentation équilibrée riche en fruits et légumes.',
      'Faites de l\'exercice régulièrement pour maintenir votre santé.',
      'Respectez les recommandations sanitaires locales.',
      'Signalez tout symptôme inhabituel à votre médecin.',
      'Évitez de partager les objets personnels avec d\'autres personnes.',
      'Surveillez la qualité de l\'air dans votre environnement.',
    ];
    
    // Retourner un conseil basé sur la date du jour pour que chaque utilisateur reçoive le même conseil par jour
    final today = DateTime.now();
    final dayOfYear = today.difference(DateTime(today.year)).inDays;
    return tips[dayOfYear % tips.length];
  }

  void _refreshData() {
    // Rafraîchir les données depuis le serveur
    // Cette méthode peut être étendue selon les besoins
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Données actualisées')),
    );
  }
}