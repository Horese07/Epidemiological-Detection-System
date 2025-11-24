import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';

class AdminPatientsScreen extends StatefulWidget {
  final String adminId;

  const AdminPatientsScreen({super.key, required this.adminId});

  @override
  State<AdminPatientsScreen> createState() => _AdminPatientsScreenState();
}

class _AdminPatientsScreenState extends State<AdminPatientsScreen> {
  List<dynamic> _patients = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    setState(() => _isLoading = true);
    try {
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      print(
          '🌐 Chargement patients depuis: $baseUrl/api/admin/patients/positifs');

      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      print(
          '📡 Envoi de la requête GET vers: $baseUrl/api/admin/patients/positifs?limit=100');
      final response = await dio.get(
        '/api/admin/patients/positifs',
        queryParameters: {'limit': 100},
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );
      print('✅ Réponse patients: ${response.statusCode}');
      if (response.statusCode == 200 && response.data != null && mounted) {
        final data = response.data as Map<String, dynamic>;
        print('📊 Données reçues: ${data['total']} patients');
        setState(() {
          _patients = (data['patients'] as List<dynamic>?) ?? [];
          _isLoading = false;
        });
        if (_patients.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aucun patient positif dans la base de données'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Erreur chargement patients: $e');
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
              onPressed: _loadPatients,
            ),
          ),
        );
      }
    }
  }

  Color _getStatutColor(String statut) {
    switch (statut) {
      case 'actif':
        return Colors.red;
      case 'guéri':
        return Colors.green;
      case 'décédé':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPatients,
              child: _patients.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.people,
                              size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'Aucun patient positif',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                              'Les patients positifs seront affichés ici'),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _loadPatients,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Actualiser'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: _patients.length,
                      itemBuilder: (context, index) {
                        final patient = _patients[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  _getStatutColor(patient['statut'] ?? 'actif'),
                              child:
                                  const Icon(Icons.person, color: Colors.white),
                            ),
                            title: Text('Patient ${patient['patient_id']}'),
                            subtitle: Text(
                              'Statut: ${patient['statut'] ?? 'N/A'}',
                              style: TextStyle(
                                color: _getStatutColor(
                                    patient['statut'] ?? 'actif'),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildDetailRow('UUID',
                                        patient['uuid_bracelet'] ?? 'N/A'),
                                    _buildDetailRow(
                                        'Maladie', patient['maladie'] ?? 'N/A'),
                                    _buildDetailRow('Date détection',
                                        patient['date_detection'] ?? 'N/A'),
                                    _buildDetailRow('Date test positif',
                                        patient['date_test_positif'] ?? 'N/A'),
                                    if (patient['notes'] != null)
                                      _buildDetailRow(
                                          'Notes', patient['notes']),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Ajouter un patient positif
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fonctionnalité à venir')),
          );
        },
        child: const Icon(Icons.add),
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
