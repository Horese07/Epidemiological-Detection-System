import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../models/contact_detail.dart';
import 'admin_scan_patient_screen.dart';
import 'admin_contacts_screen.dart';
import 'admin_create_alert_screen.dart';

/// Dashboard Admin
/// Affiché après qu'un admin scanne son QR code unique
class AdminDashboardScreen extends StatefulWidget {
  final String adminId;
  final String adminName;
  final Map<String, dynamic>? adminData;

  const AdminDashboardScreen({
    super.key,
    required this.adminId,
    required this.adminName,
    this.adminData,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildHomeScreen(),
      AdminScanPatientScreen(adminId: widget.adminId),
      AdminCreateAlertScreen(adminId: widget.adminId),
      _buildStatsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings, color: Colors.white),
            const SizedBox(width: 8),
            Text('Admin: ${widget.adminName}'),
          ],
        ),
        backgroundColor: Colors.red[700],
        foregroundColor: Colors.white,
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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner),
            label: 'Scanner Patient',
          ),
          NavigationDestination(
            icon: Icon(Icons.notification_add_outlined),
            selectedIcon: Icon(Icons.notification_add),
            label: 'Créer Alerte',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Statistiques',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Card(
            color: Colors.red[50],
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.admin_panel_settings,
                      size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Dashboard Administrateur',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.red[900],
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ID: ${widget.adminId}',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Quick Actions
          Text(
            'Actions Rapides',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              _buildQuickActionCard(
                icon: Icons.qr_code_scanner,
                title: 'Scanner Patient',
                color: Colors.blue,
                onTap: () {
                  setState(() {
                    _currentIndex = 1;
                  });
                },
              ),
              _buildQuickActionCard(
                icon: Icons.notification_add,
                title: 'Créer Alerte',
                color: Colors.orange,
                onTap: () {
                  setState(() {
                    _currentIndex = 2;
                  });
                },
              ),
              _buildQuickActionCard(
                icon: Icons.people,
                title: 'Contacts Actifs',
                color: Colors.green,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AdminContactsScreen(),
                    ),
                  );
                },
              ),
              _buildQuickActionCard(
                icon: Icons.bar_chart,
                title: 'Statistiques',
                color: Colors.purple,
                onTap: () {
                  setState(() {
                    _currentIndex = 3;
                  });
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Permissions
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lock_outline, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text(
                        'Permissions',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (widget.adminData != null &&
                      widget.adminData!['permissions'] != null)
                    ...(widget.adminData!['permissions'] as List)
                        .map((permission) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle,
                                      color: Colors.green, size: 20),
                                  const SizedBox(width: 8),
                                  Text(permission.toString()),
                                ],
                              ),
                            ))
                  else
                    const Text('Aucune permission spécifiée'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsScreen() {
    return const Center(
      child: Text('Statistiques - À venir'),
    );
  }
}
