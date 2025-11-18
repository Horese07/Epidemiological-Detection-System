import 'package:flutter/material.dart';
import '../models/alert.dart';
import '../services/api_service.dart';
import '../widgets/alert_detail_widget.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<Alert> _contactAlerts = [];
  final List<Map<String, dynamic>> _dailyTips = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Charger les alertes de contact depuis le stockage local ou le serveur
      // Charger les conseils du jour
      _loadDailyTips();
    } catch (e) {
      print('Erreur lors du chargement des notifications: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _loadDailyTips() {
    // Exemple de conseils du jour
    _dailyTips.addAll([
      {
        'id': '1',
        'title': 'Lavez-vous les mains',
        'body': 'Lavez-vous les mains régulièrement avec du savon pendant au moins 20 secondes.',
        'icon': 'hand-wash',
        'date': DateTime.now(),
      },
      {
        'id': '2',
        'title': 'Port du masque',
        'body': 'Portez un masque dans les espaces publics clos, surtout lorsque la distanciation est difficile.',
        'icon': 'mask',
        'date': DateTime.now().subtract(const Duration(days: 1)),
      },
      {
        'id': '3',
        'title': 'Distanciation physique',
        'body': 'Maintenez une distance d\'au moins 1 mètre avec les autres personnes.',
        'icon': 'distance',
        'date': DateTime.now().subtract(const Duration(days: 2)),
      },
    ]);
  }

  void _showAlertDetails(Alert alert) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return AlertDetailWidget(alert: alert);
      },
    );
  }

  Future<void> _reportFalsePositive(Alert alert) async {
    try {
      await ApiClient.reportFalsePositive(
        alert.id,
        'user_token', // Remplacer par le vrai token
        'Signalement par l\'utilisateur',
      );
      
      setState(() {
        alert.isFalsePositive = true;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Faux positif signalé avec succès')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors du signalement')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Alertes de contact'),
            Tab(text: 'Conseils du jour'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildContactAlertsTab(),
                _buildDailyTipsTab(),
              ],
            ),
    );
  }

  Widget _buildContactAlertsTab() {
    if (_contactAlerts.isEmpty) {
      return _buildEmptyState(
        Icons.notifications_none,
        'Aucune alerte de contact',
        'Vous n\'avez reçu aucune alerte de contact récemment.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _contactAlerts.length,
      itemBuilder: (context, index) {
        final alert = _contactAlerts[index];
        return _buildAlertCard(alert);
      },
    );
  }

  Widget _buildDailyTipsTab() {
    if (_dailyTips.isEmpty) {
      return _buildEmptyState(
        Icons.lightbulb_outline,
        'Aucun conseil disponible',
        'Revenez plus tard pour de nouveaux conseils de prévention.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _dailyTips.length,
      itemBuilder: (context, index) {
        final tip = _dailyTips[index];
        return _buildTipCard(tip);
      },
    );
  }

  Widget _buildAlertCard(Alert alert) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      elevation: 2,
      child: InkWell(
        onTap: () => _showAlertDetails(alert),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.warning,
                    color: alert.isFalsePositive ? Colors.grey : Colors.orange,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      alert.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: alert.isFalsePositive ? Colors.grey : null,
                      ),
                    ),
                  ),
                  if (!alert.isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                alert.message,
                style: TextStyle(
                  fontSize: 14,
                  color: alert.isFalsePositive ? Colors.grey : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    alert.formattedTimestamp,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  if (!alert.isFalsePositive)
                    TextButton(
                      onPressed: () => _reportFalsePositive(alert),
                      child: const Text('Faux positif'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTipCard(Map<String, dynamic> tip) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  _getIconForTip(tip['icon']),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tip['title'],
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tip['body'],
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatDate(tip['date']),
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(IconData icon, String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _getIconForTip(String icon) {
    switch (icon) {
      case 'hand-wash':
        return '🧼';
      case 'mask':
        return '😷';
      case 'distance':
        return '📏';
      default:
        return '💡';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'Aujourd\'hui';
    } else if (difference.inDays == 1) {
      return 'Hier';
    } else {
      return 'Il y a ${difference.inDays} jours';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}