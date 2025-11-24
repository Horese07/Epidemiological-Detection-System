import 'package:flutter/material.dart';
import '../models/crowd_place.dart';
import '../models/air_quality.dart';

class ZoneScreen extends StatefulWidget {
  const ZoneScreen({Key? key}) : super(key: key);

  @override
  State<ZoneScreen> createState() => _ZoneScreenState();
}

class _ZoneScreenState extends State<ZoneScreen> {
  String? _selectedZone;
  List<CrowdPlace> _crowdPlaces = [];
  List<AirQuality> _airQualityData = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    // Données de test pour les foules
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
      ),
      CrowdPlace(
        id: '2',
        name: 'Busway - Accès Principal',
        location: 'Busway',
        latitude: 30.4380,
        longitude: -9.5820,
        maxCapacity: 2000,
        currentCount: 1400,
        crowdLevel: 'high',
        crowdPercentage: 70.0,
        timestamp: DateTime.now(),
      ),
      CrowdPlace(
        id: '3',
        name: 'Amphi 5 - Bâtiment Principal',
        location: 'Amphi 5',
        latitude: 30.4320,
        longitude: -9.5880,
        maxCapacity: 500,
        currentCount: 400,
        crowdLevel: 'dangerous',
        crowdPercentage: 80.0,
        timestamp: DateTime.now(),
      ),
    ];

    // Données de test pour la qualité de l'air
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
      ),
      AirQuality(
        id: '2',
        location: 'Busway',
        latitude: 30.4380,
        longitude: -9.5820,
        aqi: 125,
        pm25: 65.2,
        pm10: 95.8,
        o3: 45.0,
        no2: 35.2,
        temperature: 29.1,
        humidity: 52.0,
        timestamp: DateTime.now(),
      ),
      AirQuality(
        id: '3',
        location: 'Amphi 5',
        latitude: 30.4320,
        longitude: -9.5880,
        aqi: 45,
        pm25: 18.3,
        pm10: 28.5,
        o3: 15.0,
        no2: 10.2,
        temperature: 27.5,
        humidity: 58.0,
        timestamp: DateTime.now(),
      ),
    ];
  }

  CrowdPlace? _getSelectedCrowdData() {
    if (_selectedZone == null) return null;
    return _crowdPlaces.firstWhere((p) => p.location == _selectedZone);
  }

  AirQuality? _getSelectedAirQualityData() {
    if (_selectedZone == null) return null;
    return _airQualityData.firstWhere((a) => a.location == _selectedZone);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zones'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sélectionnez une zone',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            
            // Trois boutons pour les zones
            _buildZoneButton('Terrain', Icons.location_on),
            const SizedBox(height: 12),
            _buildZoneButton('Busway', Icons.directions_bus),
            const SizedBox(height: 12),
            _buildZoneButton('Amphi 5', Icons.school),
            const SizedBox(height: 30),

            // Afficher les détails si une zone est sélectionnée
            if (_selectedZone != null) ...[
              _buildZoneDetailsCard(),
            ] else
              Center(
                child: Text(
                  'Sélectionnez une zone pour voir les détails',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildZoneButton(String zone, IconData icon) {
    final isSelected = _selectedZone == zone;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedZone = zone;
        });
      },
      child: Card(
        elevation: isSelected ? 8 : 2,
        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Row(
            children: [
              Icon(
                icon,
                size: 32,
                color: isSelected ? Colors.white : Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  zone,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isSelected ? Colors.white : Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 28,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildZoneDetailsCard() {
    final crowdData = _getSelectedCrowdData();
    final airData = _getSelectedAirQualityData();

    if (crowdData == null || airData == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Densité de Foule
        Text(
          'Densité de Foule',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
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
                      'Niveau: ${crowdData.crowdDescription}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      crowdData.crowdIcon,
                      style: const TextStyle(fontSize: 32),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: crowdData.crowdPercentage / 100,
                    minHeight: 10,
                    backgroundColor: Colors.grey[300],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getCrowdColor(crowdData.crowdLevel),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Personnes: ${crowdData.currentCount}/${crowdData.maxCapacity}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      '${crowdData.crowdPercentage.toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: _getCrowdColor(crowdData.crowdLevel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Section Qualité de l'Air
        Text(
          'Qualité de l\'Air',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 4,
          color: _getAQIBackgroundColor(airData.aqi),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Indice AQI',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Text(
                          '${airData.aqi}',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: _getAQIColor(airData.aqi),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      airData.aqiIcon,
                      style: const TextStyle(fontSize: 48),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  airData.aqiLevel,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: _getAQIColor(airData.aqi),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                
                // Polluants
                Text(
                  'Polluants (µg/m³)',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildPollutantItem('PM2.5', airData.pm25),
                    _buildPollutantItem('PM10', airData.pm10),
                    _buildPollutantItem('O₃', airData.o3),
                    _buildPollutantItem('NO₂', airData.no2),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),

                // Conditions météo
                Text(
                  'Conditions Météo',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Icon(
                          Icons.thermostat,
                          color: Colors.orange,
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${airData.temperature.toStringAsFixed(1)}°C',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Température',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Icon(
                          Icons.water_drop,
                          color: Colors.blue,
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${airData.humidity.toStringAsFixed(0)}%',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Humidité',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Recommandation
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recommandation',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        airData.recommendation,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPollutantItem(String label, double value) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value.toStringAsFixed(1),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Color _getCrowdColor(String level) {
    switch (level) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.deepOrange;
      case 'dangerous':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getAQIColor(int aqi) {
    if (aqi <= 50) return Colors.green;
    if (aqi <= 100) return Colors.yellow;
    if (aqi <= 150) return Colors.orange;
    if (aqi <= 200) return Colors.red;
    if (aqi <= 300) return Colors.purple;
    return Colors.deepPurple;
  }

  Color _getAQIBackgroundColor(int aqi) {
    if (aqi <= 50) return Colors.green.shade50;
    if (aqi <= 100) return Colors.yellow.shade50;
    if (aqi <= 150) return Colors.orange.shade50;
    if (aqi <= 200) return Colors.red.shade50;
    if (aqi <= 300) return Colors.purple.shade50;
    return Colors.deepPurple.shade50;
  }
}
