import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/health_service.dart';

class HealthServiceBottomSheet extends StatelessWidget {
  final HealthService service;

  const HealthServiceBottomSheet({
    Key? key,
    required this.service,
  }) : super(key: key);

  Future<void> _makePhoneCall(String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openMaps() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${service.latitude},${service.longitude}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // En-tête
            Row(
              children: [
                Text(
                  service.typeIcon,
                  style: const TextStyle(fontSize: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        service.typeLabel,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Adresse
            _buildInfoCard(
              context: context,
              icon: Icons.location_on,
              title: 'Adresse',
              content: service.address,
              action: TextButton(
                onPressed: _openMaps,
                child: const Text('Itinéraire'),
              ),
            ),
            const SizedBox(height: 16),
            
            // Téléphone
            if (service.phone != null)
              _buildInfoCard(
                context: context,
                icon: Icons.phone,
                title: 'Téléphone',
                content: service.phone!,
                action: TextButton(
                  onPressed: () => _makePhoneCall(service.phone!),
                  child: const Text('Appeler'),
                ),
              ),
            
            // Horaires
            if (service.hours != null)
              _buildInfoCard(
                context: context,
                icon: Icons.access_time,
                title: 'Horaires',
                content: service.hours!,
              ),
            
            // Distance
            if (service.distance != null)
              _buildInfoCard(
                context: context,
                icon: Icons.directions_walk,
                title: 'Distance',
                content: '${service.distance!.toStringAsFixed(1)} km',
              ),
            
            const SizedBox(height: 20),
            
            // Actions
            Row(
              children: [
                if (service.phone != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _makePhoneCall(service.phone!),
                      icon: const Icon(Icons.phone),
                      label: const Text('Appeler'),
                    ),
                  ),
                if (service.phone != null) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openMaps,
                    icon: const Icon(Icons.directions),
                    label: const Text('Itinéraire'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String content,
    Widget? action,
  }) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceVariant,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    content,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            if (action != null) action,
          ],
        ),
      ),
    );
  }
}