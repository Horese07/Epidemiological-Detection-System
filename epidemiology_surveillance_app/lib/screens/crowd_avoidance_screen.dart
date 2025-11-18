import 'package:flutter/material.dart';
import '../models/crowd_place.dart';

class CrowdAvoidanceScreen extends StatefulWidget {
  const CrowdAvoidanceScreen({Key? key}) : super(key: key);

  @override
  State<CrowdAvoidanceScreen> createState() => _CrowdAvoidanceScreenState();
}

class _CrowdAvoidanceScreenState extends State<CrowdAvoidanceScreen> {
  List<CrowdPlace> _crowdPlaces = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadCrowdData();
  }

  Future<void> _loadCrowdData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // DONNÉES DE TEST - À remplacer par l'API réelle
      _crowdPlaces = [
        CrowdPlace(
          id: '1',
          name: 'Terrain - Faculté des Sciences',
          location: 'Terrain',
          latitude: 30.4350,
          longitude: -9.5850,
          maxCapacity: 5000,
          currentCount: 1200,
          crowdLevel: 'low',
          crowdPercentage: 24.0,
          timestamp: DateTime.now(),
          description: 'Terrain de sport - Université Ibn Zohr',
        ),
        CrowdPlace(
          id: '2',
          name: 'Busway - Faculté des Sciences',
          location: 'Busway',
          latitude: 30.4355,
          longitude: -9.5860,
          maxCapacity: 3000,
          currentCount: 2100,
          crowdLevel: 'high',
          crowdPercentage: 70.0,
          timestamp: DateTime.now(),
          description: 'Station de bus - Très fréquentée aux heures de pointe',
        ),
        CrowdPlace(
          id: '3',
          name: 'Amphi 5 - Faculté des Sciences',
          location: 'Amphi 5',
          latitude: 30.4345,
          longitude: -9.5845,
          maxCapacity: 400,
          currentCount: 320,
          crowdLevel: 'high',
          crowdPercentage: 80.0,
          timestamp: DateTime.now(),
          description: 'Amphithéâtre - En général peu foule sauf en heures de cours',
        ),
      ];

      // Décommenter pour utiliser l'API réelle :
      // _crowdPlaces = await ApiClient.getCrowdPlaces();

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de chargement: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Color _getCrowdColor(String level) {
    switch (level) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.red;
      case 'dangerous':
        return Colors.deepPurple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Anti-Foule 🚫👥'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadCrowdData,
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _crowdPlaces.length,
              itemBuilder: (context, index) {
                final place = _crowdPlaces[index];
                final crowdColor = _getCrowdColor(place.crowdLevel);

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: crowdColor, width: 2),
                  ),
                  child: InkWell(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (context) => _buildDetailSheet(place),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Titre et icône
                          Row(
                            children: [
                              Text(
                                place.crowdIcon,
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      place.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      place.location,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Barre de progression
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: place.crowdPercentage / 100,
                              minHeight: 10,
                              backgroundColor: Colors.grey[300],
                              valueColor: AlwaysStoppedAnimation<Color>(crowdColor),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Pourcentage et nombre
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${place.crowdPercentage.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: crowdColor,
                                ),
                              ),
                              Text(
                                '${place.currentCount} / ${place.maxCapacity}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Niveau de foule
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: crowdColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              place.crowdDescription,
                              style: TextStyle(
                                fontSize: 12,
                                color: crowdColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLoading ? null : _loadCrowdData,
        tooltip: 'Rafraîchir les données',
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildDetailSheet(CrowdPlace place) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Titre
            Row(
              children: [
                Text(place.crowdIcon, style: const TextStyle(fontSize: 40)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        place.location,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Description
            if (place.description != null) ...[
              Text(
                'Description',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(place.description!),
              const SizedBox(height: 20),
            ],

            // Détails de la foule
            Text(
              'Détails de la foule',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _buildDetailRow('Niveau', place.crowdDescription),
            _buildDetailRow('Capacité actuelle', '${place.currentCount}/${place.maxCapacity}'),
            _buildDetailRow('Pourcentage', '${place.crowdPercentage.toStringAsFixed(1)}%'),
            _buildDetailRow(
              'Mise à jour',
              '${place.timestamp.hour}:${place.timestamp.minute.toString().padLeft(2, '0')}',
            ),

            const SizedBox(height: 20),

            // Recommandation
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getCrowdColor(place.crowdLevel).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getCrowdColor(place.crowdLevel),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: _getCrowdColor(place.crowdLevel),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      place.crowdLevel == 'low'
                          ? 'Bon moment pour visiter cette place!'
                          : place.crowdLevel == 'medium'
                              ? 'C\'est modérément foule. Préparez-vous!'
                              : 'Cette place est très foule. Évitez si possible!',
                      style: TextStyle(
                        color: _getCrowdColor(place.crowdLevel),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
