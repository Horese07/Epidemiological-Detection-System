import 'package:flutter/material.dart';
import '../models/environment.dart';

class EnvironmentWidget extends StatelessWidget {
  final EnvironmentData environmentData;

  const EnvironmentWidget({
    Key? key,
    required this.environmentData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ma zone actuelle',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  environmentData.zoneName,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Qualité de l'air
            _buildEnvironmentMetric(
              icon: Icons.air,
              label: 'Qualité de l\'air',
              value: environmentData.airQualityStatus,
              color: environmentData.airQualityColor,
              trailing: Text(
                environmentData.airQuality.toStringAsFixed(0),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: environmentData.airQualityColor,
                ),
              ),
            ),
            const SizedBox(height: 12),
            
            // Température et humidité
            Row(
              children: [
                Expanded(
                  child: _buildEnvironmentMetric(
                    icon: Icons.thermostat,
                    label: 'Température',
                    value: '${environmentData.temperature.toStringAsFixed(1)}°C',
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildEnvironmentMetric(
                    icon: Icons.water_drop,
                    label: 'Humidité',
                    value: '${environmentData.humidity.toStringAsFixed(0)}%',
                    color: Colors.lightBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Niveau de foule
            _buildEnvironmentMetric(
              icon: Icons.people,
              label: 'Niveau de foule',
              value: environmentData.crowdLevelStatus,
              color: environmentData.crowdLevelColor,
              trailing: Text(
                '${environmentData.crowdLevel} pers.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: environmentData.crowdLevelColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            
            // Dernière mise à jour
            Text(
              'Dernière mise à jour: ${_formatTime(environmentData.lastUpdate)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvironmentMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
        color: color.withOpacity(0.1),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) {
      return 'À l\'instant';
    } else if (difference.inHours < 1) {
      return 'Il y a ${difference.inMinutes} min';
    } else if (difference.inDays < 1) {
      return 'Il y a ${difference.inHours}h';
    } else {
      return '${dateTime.day}/${dateTime.month} ${dateTime.hour}h${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }
}