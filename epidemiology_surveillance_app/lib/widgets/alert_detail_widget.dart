import 'package:flutter/material.dart';
import '../models/alert.dart';

class AlertDetailWidget extends StatelessWidget {
  final Alert alert;

  const AlertDetailWidget({
    Key? key,
    required this.alert,
  }) : super(key: key);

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
            Row(
              children: [
                _buildAlertIcon(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    alert.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Message principal
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                alert.message,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 20),
            
            // Informations détaillées
            if (alert.metadata.isNotEmpty) ...[
              Text(
                'Informations détaillées',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              ...alert.metadata.entries.map((entry) => _buildDetailRow(
                entry.key,
                entry.value.toString(),
              )),
              const SizedBox(height: 20),
            ],
            
            // Horodatage
            Text(
              'Date et heure',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildDetailRow('Date', alert.formattedTimestamp),
            const SizedBox(height: 20),
            
            // Actions
            if (!alert.isFalsePositive) ...[
              Text(
                'Actions',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        // Signaler un faux positif
                        Navigator.pop(context);
                      },
                      child: const Text('Signaler un faux positif'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        // Marquer comme lu
                        Navigator.pop(context);
                      },
                      child: const Text('Marquer comme lu'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAlertIcon() {
    IconData icon;
    Color color;

    switch (alert.type) {
      case 'contact':
        icon = Icons.people;
        color = Colors.orange;
        break;
      case 'air_quality':
        icon = Icons.air;
        color = Colors.red;
        break;
      case 'crowd_level':
        icon = Icons.people_outline;
        color = Colors.blue;
        break;
      default:
        icon = Icons.notifications;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 32),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}