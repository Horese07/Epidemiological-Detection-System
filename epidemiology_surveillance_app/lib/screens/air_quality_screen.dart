import 'package:flutter/material.dart';
import '../models/air_quality.dart';

class AirQualityScreen extends StatefulWidget {
  const AirQualityScreen({super.key});

  @override
  State<AirQualityScreen> createState() => _AirQualityScreenState();
}

class _AirQualityScreenState extends State<AirQualityScreen> {
  List<AirQuality> _airQualityData = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAirQualityData();
  }

  Future<void> _loadAirQualityData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // DONNÉES DE TEST - À remplacer par l'API réelle
      _airQualityData = [
        AirQuality(
          id: '1',
          location: 'Terrain',
          latitude: 30.4350,
          longitude: -9.5850,
          aqi: 65,
          pm25: 28.5,
          pm10: 42.3,
          o3: 25.0,
          no2: 15.5,
          temperature: 28.3,
          humidity: 55.0,
          timestamp: DateTime.now(),
          description: 'Terrain de sport - Qualité de l\'air modérée',
        ),
        AirQuality(
          id: '2',
          location: 'Busway',
          latitude: 30.4355,
          longitude: -9.5860,
          aqi: 125,
          pm25: 68.5,
          pm10: 95.8,
          o3: 35.2,
          no2: 28.7,
          temperature: 27.8,
          humidity: 58.0,
          timestamp: DateTime.now(),
          description:
              'Station de bus - Qualité de l\'air mauvaise (trafic élevé)',
        ),
        AirQuality(
          id: '3',
          location: 'Amphi 5',
          latitude: 30.4345,
          longitude: -9.5845,
          aqi: 45,
          pm25: 18.3,
          pm10: 28.5,
          o3: 18.0,
          no2: 12.2,
          temperature: 26.5,
          humidity: 60.0,
          timestamp: DateTime.now(),
          description: 'Amphithéâtre - Bonne qualité de l\'air',
        ),
      ];

      // Décommenter pour utiliser l'API réelle :
      // _airQualityData = await ApiClient.getAirQuality();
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

  Color _getAQIColor(int aqi) {
    if (aqi <= 50) return Colors.green;
    if (aqi <= 100) return Colors.lightGreen;
    if (aqi <= 150) return Colors.orange;
    if (aqi <= 200) return Colors.red;
    if (aqi <= 300) return Colors.purple;
    return Colors.deepPurple;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qualité de l\'Air 💨'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadAirQualityData,
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _airQualityData.length,
              itemBuilder: (context, index) {
                final data = _airQualityData[index];
                final aqiColor = _getAQIColor(data.aqi);

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: aqiColor, width: 2),
                  ),
                  child: InkWell(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) => _buildDetailSheet(data),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Titre et icône AQI
                          Row(
                            children: [
                              Text(
                                data.aqiIcon,
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      data.location,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      data.aqiLevel,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: aqiColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // AQI Value
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: aqiColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'AQI ${data.aqi}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Pollutants
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildPollutantCard('PM2.5',
                                  '${data.pm25.toStringAsFixed(1)} µg/m³'),
                              _buildPollutantCard('PM10',
                                  '${data.pm10.toStringAsFixed(1)} µg/m³'),
                              _buildPollutantCard(
                                  'O₃', '${data.o3.toStringAsFixed(1)} ppb'),
                              _buildPollutantCard(
                                  'NO₂', '${data.no2.toStringAsFixed(1)} ppb'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLoading ? null : _loadAirQualityData,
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

  Widget _buildPollutantCard(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailSheet(AirQuality data) {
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
                Text(data.aqiIcon, style: const TextStyle(fontSize: 40)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.location,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        data.aqiLevel,
                        style: TextStyle(
                          color: _getAQIColor(data.aqi),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // AQI Gauge
            Center(
              child: Column(
                children: [
                  Text(
                    'Indice de Qualité de l\'Air (AQI)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _getAQIColor(data.aqi).withOpacity(0.2),
                      border: Border.all(
                        color: _getAQIColor(data.aqi),
                        width: 3,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            data.aqi.toString(),
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: _getAQIColor(data.aqi),
                            ),
                          ),
                          Text(
                            data.aqiLevel,
                            style: TextStyle(
                              fontSize: 14,
                              color: _getAQIColor(data.aqi),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Recommandation
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getAQIColor(data.aqi).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getAQIColor(data.aqi),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb_outline, color: _getAQIColor(data.aqi)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      data.recommendation,
                      style: TextStyle(
                        color: _getAQIColor(data.aqi),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Polluants détaillés
            Text(
              'Polluants atmosphériques',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _buildPollutantRow('PM2.5 (Matières fines)',
                '${data.pm25.toStringAsFixed(1)} µg/m³', 'Particules fines'),
            _buildPollutantRow('PM10', '${data.pm10.toStringAsFixed(1)} µg/m³',
                'Particules grossières'),
            _buildPollutantRow('O₃ (Ozone)',
                '${data.o3.toStringAsFixed(1)} ppb', 'Polluant secondaire'),
            _buildPollutantRow('NO₂ (Dioxyde d\'azote)',
                '${data.no2.toStringAsFixed(1)} ppb', 'Émissions trafic'),

            const SizedBox(height: 20),

            // Données environnementales
            Text(
              'Données environnementales',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _buildDetailRow(
                'Température', '${data.temperature.toStringAsFixed(1)}°C'),
            _buildDetailRow('Humidité', '${data.humidity.toStringAsFixed(1)}%'),
            _buildDetailRow(
              'Mise à jour',
              '${data.timestamp.hour}:${data.timestamp.minute.toString().padLeft(2, '0')}',
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPollutantRow(String name, String value, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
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
