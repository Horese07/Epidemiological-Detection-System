import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/health_service.dart';
import '../services/api_service.dart';
import '../widgets/health_service_bottom_sheet.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  Position? _currentPosition;
  List<HealthService> _healthServices = [];
  bool _isLoading = false;
  bool _isLocationLoading = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadHealthServices();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLocationLoading = true;
    });

    try {
      // Pour Agadir, on utilise les coordonnées fixes
      // Agadir: 30.4278° N, 9.5981° W
      _currentPosition = Position(
        latitude: 30.4278,
        longitude: -9.5981,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );

      // Centrer la carte sur Agadir
      if (_currentPosition != null) {
        _mapController.move(
          LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          14, // Zoom adapté pour voir toute la ville
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de localisation: $e')),
      );
    } finally {
      setState(() {
        _isLocationLoading = false;
      });
    }
  }

  Future<void> _loadHealthServices() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Position par défaut: Agadir, Maroc (30.4278° N, 9.5981° W)
      final latitude = _currentPosition?.latitude ?? 30.4278;
      final longitude = _currentPosition?.longitude ?? -9.5981;
      
      // DONNÉES DE TEST POUR AGADIR - Remplacer par API réelle si disponible
      _healthServices = [
        // 🏥 Hôpitaux publics
        HealthService(
          id: '1',
          name: 'Centre Hospitalier Universitaire (CHU) Agadir',
          type: 'hospital',
          address: 'Avenue Hassan II, Agadir',
          latitude: 30.4312,
          longitude: -9.5956,
          phone: '+212 5 28 23 20 00',
          distance: 0.4,
        ),
        HealthService(
          id: '2',
          name: 'Hôpital Ibn Sina',
          type: 'hospital',
          address: 'Quartier Maamoura, Agadir',
          latitude: 30.4198,
          longitude: -9.5845,
          phone: '+212 5 28 84 08 70',
          distance: 1.2,
        ),
        
        // 🚑 Urgences
        HealthService(
          id: '3',
          name: 'Urgences - Clinique Argan',
          type: 'emergency',
          address: 'Boulevard Mohamed V, Agadir',
          latitude: 30.4250,
          longitude: -9.5980,
          phone: '+212 5 28 84 10 10',
          distance: 0.3,
        ),
        HealthService(
          id: '4',
          name: 'Urgences - CHU Agadir',
          type: 'emergency',
          address: 'Avenue Hassan II, Agadir',
          latitude: 30.4320,
          longitude: -9.5945,
          phone: '+212 5 28 23 20 00',
          distance: 0.5,
        ),
        
        // 🧪 Laboratoires de dépistage
        HealthService(
          id: '5',
          name: 'Laboratoire Agadir Test',
          type: 'laboratory',
          address: 'Rue de la Plage, Agadir',
          latitude: 30.4160,
          longitude: -9.5800,
          phone: '+212 5 28 84 55 55',
          distance: 1.8,
        ),
        HealthService(
          id: '6',
          name: 'Bio-Santé Laboratoire',
          type: 'laboratory',
          address: 'Quartier Nouveau Talborjt, Agadir',
          latitude: 30.4450,
          longitude: -9.6100,
          phone: '+212 5 28 82 22 22',
          distance: 2.1,
        ),
        
        // 💊 Pharmacies
        HealthService(
          id: '7',
          name: 'Pharmacie El Noor',
          type: 'pharmacy',
          address: 'Avenue du Caire, Agadir',
          latitude: 30.4280,
          longitude: -9.5920,
          phone: '+212 5 28 84 30 30',
          distance: 0.2,
        ),
        HealthService(
          id: '8',
          name: 'Pharmacie Al Farabi',
          type: 'pharmacy',
          address: 'Boulevard Hassan II, Agadir',
          latitude: 30.4200,
          longitude: -9.6050,
          phone: '+212 5 28 84 40 40',
          distance: 0.8,
        ),
        HealthService(
          id: '9',
          name: 'Pharmacie Centrale Agadir',
          type: 'pharmacy',
          address: 'Rue Iguidi, Agadir',
          latitude: 30.4350,
          longitude: -9.5850,
          phone: '+212 5 28 84 50 50',
          distance: 1.1,
        ),
        
        // 🧼 Points de désinfection
        HealthService(
          id: '10',
          name: 'Point de Désinfection - Centre Ville',
          type: 'disinfection',
          address: 'Place Salam, Agadir',
          latitude: 30.4270,
          longitude: -9.5965,
          phone: '+212 5 28 84 60 60',
          distance: 0.1,
        ),
        HealthService(
          id: '11',
          name: 'Point de Désinfection - Port',
          type: 'disinfection',
          address: 'Port d\'Agadir, Agadir',
          latitude: 30.4100,
          longitude: -9.5600,
          phone: '+212 5 28 84 70 70',
          distance: 2.5,
        ),
      ];
      
      // Décommenter pour utiliser l'API réelle au lieu des données de test :
      // _healthServices = await ApiClient.getHealthServices(
      //   latitude,
      //   longitude,
      //   5000, // Rayon de 5 km
      // );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement des services: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _centerOnUser() {
    if (_currentPosition != null) {
      _mapController.move(
        LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        15,
      );
    }
  }

  void _showHealthServiceDetails(HealthService service) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return HealthServiceBottomSheet(service: service);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Services de santé à proximité'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _isLocationLoading ? null : _centerOnUser,
            tooltip: 'Me localiser',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadHealthServices,
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              center: _currentPosition != null
                  ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                  : const LatLng(30.4278, -9.5981), // Agadir par défaut
              zoom: 14,
              maxZoom: 18,
              minZoom: 12, // Zoom minimum pour rester sur Agadir
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
              ),
              MarkerLayer(
                markers: [
                  // Marqueur de la position actuelle
                  if (_currentPosition != null)
                    Marker(
                      point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                      width: 40,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  
                  // Marqueurs des services de santé
                  ..._healthServices.map((service) => Marker(
                    point: service.location,
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _showHealthServiceDetails(service),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _getServiceColor(service.type),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            service.typeIcon,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ),
                  )).toList(),
                ],
              ),
            ],
          ),
          
          // Légende
          Positioned(
            bottom: 20,
            left: 20,
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Légende',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    _buildLegendItem('🏥', 'Hôpitaux'),
                    _buildLegendItem('🚑', 'Urgences'),
                    _buildLegendItem('🧪', 'Laboratoires'),
                    _buildLegendItem('💊', 'Pharmacies'),
                    _buildLegendItem('🧼', 'Points de désinfection'),
                  ],
                ),
              ),
            ),
          ),
          
          // Indicateur de chargement
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLoading ? null : _loadHealthServices,
        child: _isLoading 
            ? const CircularProgressIndicator(color: Colors.white)
            : const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildLegendItem(String icon, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Color _getServiceColor(String type) {
    switch (type) {
      case 'hospital':
        return Colors.red;
      case 'emergency':
        return Colors.orange;
      case 'laboratory':
        return Colors.purple;
      case 'pharmacy':
        return Colors.green;
      case 'disinfection':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}