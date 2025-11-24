import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import 'admin_patients_screen.dart';
import 'admin_contacts_risque_screen.dart';
import 'admin_alertes_screen.dart';
import 'admin_statistiques_screen.dart';
import 'admin_scan_patient_screen.dart';
import 'admin_zones_screen.dart';
import 'admin_notifications_screen.dart';
import 'admin_settings_screen.dart';

/// Dashboard Admin Dynamique avec données en temps réel
class AdminDashboardDynamicScreen extends StatefulWidget {
  final String adminId;
  final String adminName;

  const AdminDashboardDynamicScreen({
    super.key,
    required this.adminId,
    required this.adminName,
  });

  @override
  State<AdminDashboardDynamicScreen> createState() => _AdminDashboardDynamicScreenState();
}

class _AdminDashboardDynamicScreenState extends State<AdminDashboardDynamicScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 0;
  Map<String, dynamic>? _dashboardStats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    setState(() => _isLoading = true);
    try {
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      print('🌐 Tentative de connexion à: $baseUrl/api/admin/dashboard/stats');
      
      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      print('📡 Envoi de la requête GET vers: $baseUrl/api/admin/dashboard/stats');
      final response = await dio.get(
        '/api/admin/dashboard/stats',
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );
      print('✅ Réponse reçue: ${response.statusCode}');
      print('📊 Données: ${response.data}');
      
      if (response.statusCode == 200 && response.data != null) {
        setState(() {
          _dashboardStats = response.data as Map<String, dynamic>;
          _isLoading = false;
        });
        print('✅ Statistiques chargées avec succès');
      } else {
        print('⚠️ Réponse avec statut: ${response.statusCode}');
        throw Exception('Réponse invalide: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Erreur chargement stats: $e');
      print('❌ Type d\'erreur: ${e.runtimeType}');
      if (e is DioException) {
        print('❌ DioException type: ${e.type}');
        print('❌ DioException message: ${e.message}');
        print('❌ DioException response: ${e.response?.data}');
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
          // Ne pas initialiser avec des valeurs par défaut, laisser null pour afficher le message d'erreur
          _dashboardStats = null;
        });
        // Afficher un message d'erreur
        if (mounted) {
          final errorMessage = e is DioException 
              ? 'Erreur de connexion au backend. Vérifiez que le serveur est démarré sur http://localhost:8000'
              : 'Erreur: ${e.toString()}';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Réessayer',
                onPressed: _loadDashboardStats,
              ),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildHomeScreen(),
      AdminScanPatientScreen(adminId: widget.adminId),
      AdminPatientsScreen(adminId: widget.adminId),
      AdminContactsRisqueScreen(adminId: widget.adminId),
      AdminAlertesScreen(adminId: widget.adminId),
      AdminStatistiquesScreen(adminId: widget.adminId),
    ];

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Admin: ${widget.adminName}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              )
            else
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadDashboardStats,
                tooltip: 'Actualiser',
              ),
          ],
        ),
        backgroundColor: Colors.red[700],
        foregroundColor: Colors.white,
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(color: Colors.red[100]),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.admin_panel_settings, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      widget.adminName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text('ID: ${widget.adminId}'),
                  ],
                ),
              ),
              _buildDrawerItem(
                icon: Icons.home,
                title: 'Dashboard',
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 0);
                },
              ),
              _buildDrawerItem(
                icon: Icons.qr_code_scanner,
                title: 'Scanner Patient',
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 1);
                },
              ),
              _buildDrawerItem(
                icon: Icons.people,
                title: 'Patients',
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 2);
                },
              ),
              _buildDrawerItem(
                icon: Icons.warning,
                title: 'Contacts à risque',
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 3);
                },
              ),
              _buildDrawerItem(
                icon: Icons.notifications_active,
                title: 'Alertes',
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 4);
                },
              ),
              _buildDrawerItem(
                icon: Icons.bar_chart,
                title: 'Statistiques',
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _currentIndex = 5);
                },
              ),
              const Divider(),
              _buildDrawerItem(
                icon: Icons.map,
                title: 'Zones & Environnement',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminZonesScreen(adminId: widget.adminId),
                    ),
                  );
                },
              ),
              _buildDrawerItem(
                icon: Icons.campaign,
                title: 'Notifications / Conseils',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminNotificationsScreen(adminId: widget.adminId),
                    ),
                  );
                },
              ),
              _buildDrawerItem(
                icon: Icons.settings,
                title: 'Paramètres',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminSettingsScreen(
                        adminId: widget.adminId,
                        adminName: widget.adminName,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
            if (index == 0) _loadDashboardStats();
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner),
            label: 'Scanner',
          ),
          NavigationDestination(
            icon: Icon(Icons.people),
            selectedIcon: Icon(Icons.people),
            label: 'Patients',
          ),
          NavigationDestination(
            icon: Icon(Icons.warning),
            selectedIcon: Icon(Icons.warning),
            label: 'Risques',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alertes',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeScreen() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
                    const Icon(Icons.admin_panel_settings, size: 64, color: Colors.red),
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

            // Statistiques principales
            if (_dashboardStats != null && _dashboardStats!.isNotEmpty && _dashboardStats!.containsKey('timestamp')) ...[
              Text(
                'Vue d\'ensemble',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              _buildResponsiveWrap(
                [
                  _buildStatCard(
                    'Patients Actifs',
                    '${_dashboardStats!['patients_actifs'] ?? 0}',
                    Icons.people,
                    Colors.red,
                  ),
                  _buildStatCard(
                    'Contacts Risque',
                    '${_dashboardStats!['contacts_risque_total'] ?? 0}',
                    Icons.warning,
                    Colors.orange,
                  ),
                  _buildStatCard(
                    'Critiques',
                    '${_dashboardStats!['contacts_critiques'] ?? 0}',
                    Icons.dangerous,
                    Colors.deepOrange,
                  ),
                  _buildStatCard(
                    'Alertes Actives',
                    '${_dashboardStats!['alertes_actives'] ?? 0}',
                    Icons.notifications_active,
                    Colors.blue,
                  ),
                ],
              ),
            ] else if (!_isLoading) ...[
              // Message si pas de données ou erreur
              Card(
                color: Colors.orange[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.warning, color: Colors.orange, size: 48),
                      const SizedBox(height: 8),
                      const Text(
                        'Impossible de charger les données',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Vérifiez que le backend est démarré sur http://localhost:8000',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _loadDashboardStats,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Actualiser'),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Actions rapides
            Text(
              'Actions Rapides',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            _buildResponsiveWrap(
              [
                _buildQuickActionCard(
                  icon: Icons.qr_code_scanner,
                  title: 'Scanner Patient',
                  color: Colors.blue,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
                _buildQuickActionCard(
                  icon: Icons.people,
                  title: 'Patients Positifs',
                  color: Colors.red,
                  onTap: () => setState(() => _currentIndex = 2),
                ),
                _buildQuickActionCard(
                  icon: Icons.warning,
                  title: 'Contacts Risque',
                  color: Colors.orange,
                  onTap: () => setState(() => _currentIndex = 3),
                ),
                _buildQuickActionCard(
                  icon: Icons.notifications,
                  title: 'Alertes',
                  color: Colors.blue,
                  onTap: () => setState(() => _currentIndex = 4),
                ),
                _buildQuickActionCard(
                  icon: Icons.bar_chart,
                  title: 'Statistiques',
                  color: Colors.purple,
                  onTap: () => setState(() => _currentIndex = 5),
                ),
                _buildQuickActionCard(
                  icon: Icons.map,
                  title: 'Zones & anti-foule',
                  color: Colors.green,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AdminZonesScreen(adminId: widget.adminId),
                      ),
                    );
                  },
                ),
                _buildQuickActionCard(
                  icon: Icons.campaign,
                  title: 'Notifications / conseils',
                  color: Colors.indigo,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AdminNotificationsScreen(adminId: widget.adminId),
                      ),
                    );
                  },
                ),
                _buildQuickActionCard(
                  icon: Icons.settings,
                  title: 'Paramètres',
                  color: Colors.black87,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminSettingsScreen(
                          adminId: widget.adminId,
                          adminName: widget.adminName,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16), // Padding en bas pour éviter l'overflow
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: onTap,
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 13,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResponsiveWrap(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth == double.infinity
            ? MediaQuery.of(context).size.width
            : constraints.maxWidth;
        final crossAxisCount = availableWidth >= 900
            ? 3
            : availableWidth >= 600
                ? 2
                : 1;
        const spacing = 12.0;
        final tileWidth = crossAxisCount == 1
            ? availableWidth
            : (availableWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map(
                (child) => ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: tileWidth,
                    maxWidth: tileWidth,
                  ),
                  child: child,
                ),
              )
              .toList(),
        );
      },
    );
  }
}

