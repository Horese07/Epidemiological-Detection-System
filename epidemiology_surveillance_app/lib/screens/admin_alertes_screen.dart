import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';

class AdminAlertesScreen extends StatefulWidget {
  final String adminId;

  const AdminAlertesScreen({super.key, required this.adminId});

  @override
  State<AdminAlertesScreen> createState() => _AdminAlertesScreenState();
}

class _AdminAlertesScreenState extends State<AdminAlertesScreen> {
  List<dynamic> _alertes = [];
  bool _isLoading = true;
  String? _selectedStatut;

  @override
  void initState() {
    super.initState();
    _loadAlertes();
  }

  Future<void> _loadAlertes({String? statut}) async {
    setState(() {
      _isLoading = true;
      _selectedStatut = statut;
    });
    try {
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      print('🌐 Chargement alertes depuis: $baseUrl/api/admin/alertes');

      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      final queryParams = <String, dynamic>{'limit': 100};
      if (statut != null) {
        queryParams['statut'] = statut;
      }

      print(
          '📡 Envoi de la requête GET vers: $baseUrl/api/admin/alertes avec params: $queryParams');
      final response = await dio.get(
        '/api/admin/alertes',
        queryParameters: queryParams,
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );
      print('✅ Réponse alertes: ${response.statusCode}');
      if (response.statusCode == 200 && response.data != null && mounted) {
        final data = response.data as Map<String, dynamic>;
        print('📊 Données reçues: ${data['total']} alertes');
        setState(() {
          _alertes = (data['alertes'] as List<dynamic>?) ?? [];
          _isLoading = false;
        });
        if (_alertes.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aucune alerte dans la base de données'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Erreur chargement alertes: $e');
      print('❌ Type d\'erreur: ${e.runtimeType}');
      if (e is DioException) {
        print('❌ DioException type: ${e.type}');
        print('❌ DioException message: ${e.message}');
      }
      if (mounted) {
        setState(() => _isLoading = false);
        final errorMessage = e is DioException
            ? 'Erreur de connexion. Vérifiez que le backend est démarré sur http://localhost:8000'
            : 'Erreur: ${e.toString().length > 100 ? "${e.toString().substring(0, 100)}..." : e.toString()}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Réessayer',
              onPressed: () => _loadAlertes(statut: _selectedStatut),
            ),
          ),
        );
      }
    }
  }

  Color _getNiveauColor(String niveau) {
    switch (niveau) {
      case 'critique':
        return Colors.red;
      case 'eleve':
        return Colors.orange;
      case 'modere':
        return Colors.yellow[700]!;
      case 'faible':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Filtres
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.grey[100],
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    value: _selectedStatut,
                    hint: const Text('Tous les statuts'),
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Tous')),
                      DropdownMenuItem(value: 'active', child: Text('Actives')),
                      DropdownMenuItem(
                          value: 'expiree', child: Text('Expirées')),
                      DropdownMenuItem(
                          value: 'annulee', child: Text('Annulées')),
                    ],
                    onChanged: (value) => _loadAlertes(statut: value),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => _loadAlertes(statut: _selectedStatut),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Les nouvelles alertes se créent désormais depuis le flux de scan patient. '
                    'Scannez un QR code pour sélectionner les contacts ciblés puis rédiger l’alerte.',
                    style: TextStyle(color: Colors.blueGrey[700]),
                  ),
                ),
              ],
            ),
          ),
          // Liste
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => _loadAlertes(statut: _selectedStatut),
                    child: _alertes.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.notifications_none,
                                    size: 64, color: Colors.grey),
                                const SizedBox(height: 16),
                                const Text(
                                  'Aucune alerte',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                const Text('Les alertes seront affichées ici'),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      _loadAlertes(statut: _selectedStatut),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Actualiser'),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(8),
                            itemCount: _alertes.length,
                            itemBuilder: (context, index) {
                              final alerte = _alertes[index];
                              final niveau =
                                  alerte['niveau_urgence'] ?? 'modere';
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ExpansionTile(
                                  leading: CircleAvatar(
                                    backgroundColor: _getNiveauColor(niveau),
                                    child: const Icon(Icons.notifications,
                                        color: Colors.white),
                                  ),
                                  title: Text(alerte['titre'] ?? 'Sans titre'),
                                  subtitle: Text(
                                    '${alerte['type_alerte'] ?? 'N/A'} - ${alerte['niveau_urgence'] ?? 'N/A'}',
                                    style: TextStyle(
                                      color: _getNiveauColor(niveau),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _buildDetailRow('Message',
                                              alerte['message'] ?? 'N/A'),
                                          _buildDetailRow('Zone',
                                              alerte['zone_nom'] ?? 'Générale'),
                                          _buildDetailRow('Date début',
                                              alerte['date_debut'] ?? 'N/A'),
                                          if (alerte['date_fin'] != null)
                                            _buildDetailRow(
                                                'Date fin', alerte['date_fin']),
                                          _buildDetailRow('Statut',
                                              alerte['statut'] ?? 'N/A'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }
}
