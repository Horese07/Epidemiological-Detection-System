import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';

class AdminContactsRisqueScreen extends StatefulWidget {
  final String adminId;

  const AdminContactsRisqueScreen({super.key, required this.adminId});

  @override
  State<AdminContactsRisqueScreen> createState() => _AdminContactsRisqueScreenState();
}

class _AdminContactsRisqueScreenState extends State<AdminContactsRisqueScreen> {
  List<dynamic> _contacts = [];
  bool _isLoading = true;
  String? _selectedNiveau;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts({String? niveau}) async {
    setState(() {
      _isLoading = true;
      _selectedNiveau = niveau;
    });
    try {
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      final url = niveau != null
          ? '/api/admin/contacts/risque?limit=100&niveau=$niveau'
          : '/api/admin/contacts/risque?limit=100';
      print('🌐 Chargement contacts risque depuis: $baseUrl$url');
      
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
      if (niveau != null) {
        queryParams['niveau'] = niveau;
      }
      
      print('📡 Envoi de la requête GET vers: $baseUrl/api/admin/contacts/risque avec params: $queryParams');
      final response = await dio.get(
        '/api/admin/contacts/risque',
        queryParameters: queryParams,
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );
      print('✅ Réponse contacts risque: ${response.statusCode}');
      if (response.statusCode == 200 && response.data != null && mounted) {
        final data = response.data as Map<String, dynamic>;
        print('📊 Données reçues: ${data['total']} contacts à risque');
        setState(() {
          _contacts = (data['contacts'] as List<dynamic>?) ?? [];
          _isLoading = false;
        });
        if (_contacts.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aucun contact à risque dans la base de données'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Erreur chargement contacts risque: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Réessayer',
              onPressed: () => _loadContacts(niveau: _selectedNiveau),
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
      case 'moyen':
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
                    value: _selectedNiveau,
                    hint: const Text('Tous les niveaux'),
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: null, child: Text('Tous')),
                      DropdownMenuItem(value: 'critique', child: Text('Critique')),
                      DropdownMenuItem(value: 'eleve', child: Text('Élevé')),
                      DropdownMenuItem(value: 'moyen', child: Text('Moyen')),
                      DropdownMenuItem(value: 'faible', child: Text('Faible')),
                    ],
                    onChanged: (value) => _loadContacts(niveau: value),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => _loadContacts(niveau: _selectedNiveau),
                ),
              ],
            ),
          ),
          // Liste
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => _loadContacts(niveau: _selectedNiveau),
                    child: _contacts.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.warning_amber, size: 64, color: Colors.grey),
                                const SizedBox(height: 16),
                                const Text(
                                  'Aucun contact à risque',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                const Text('Les contacts à risque seront affichés ici'),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () => _loadContacts(niveau: _selectedNiveau),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Actualiser'),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(8),
                            itemCount: _contacts.length,
                            itemBuilder: (context, index) {
                              final contact = _contacts[index];
                              final niveau = contact['niveau_risque'] ?? 'N/A';
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ExpansionTile(
                                  leading: CircleAvatar(
                                    backgroundColor: _getNiveauColor(niveau),
                                    child: Text(
                                      '${contact['score_risque'] ?? 0}',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text('Contact ${contact['risque_id']}'),
                                  subtitle: Text(
                                    'Niveau: $niveau',
                                    style: TextStyle(
                                      color: _getNiveauColor(niveau),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildDetailRow('UUID', contact['uuid_bracelet'] ?? 'N/A'),
                                          _buildDetailRow('Score risque', '${contact['score_risque'] ?? 0}/100'),
                                          _buildDetailRow('Distance moyenne', '${contact['distance_moyenne'] ?? 'N/A'} m'),
                                          _buildDetailRow('Durée contact', '${contact['duree_contact_minutes'] ?? 'N/A'} min'),
                                          _buildDetailRow('Zone', contact['zone_nom'] ?? 'N/A'),
                                          _buildDetailRow('Statut', contact['statut'] ?? 'N/A'),
                                          if (contact['resultat_test'] != null)
                                            _buildDetailRow('Résultat test', contact['resultat_test']),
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
            width: 120,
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

