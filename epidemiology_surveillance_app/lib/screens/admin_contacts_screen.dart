import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/contact_detail.dart';
import 'admin_contacts_with_selection.dart';

/// Écran d'affichage des contacts d'un patient avec tableau structuré
class AdminContactsScreen extends StatelessWidget {
  final PatientContactsResponse? contactsResponse;
  final String? patientHash;
  final Map<String, dynamic>? postgresData; // Données depuis PostgreSQL
  final String? patientMac; // MAC address du patient
  final String? adminId;

  const AdminContactsScreen({
    super.key,
    this.contactsResponse,
    this.patientHash,
    this.postgresData,
    this.patientMac,
    this.adminId,
  });

  @override
  Widget build(BuildContext context) {
    // Si on a des données PostgreSQL, les utiliser
    if (postgresData != null) {
      return _buildPostgresView(context);
    }

    // Sinon, utiliser l'ancien format
    if (contactsResponse == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contacts')),
        body: const Center(child: Text('Aucune donnée disponible')),
      );
    }

    return _buildLegacyView(context);
  }

  Widget _buildLegacyView(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts du Patient'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Header avec résumé
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue[50],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Résumé',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'Contacts Réels',
                        '${contactsResponse!.summary.totalRealContacts}',
                        Icons.people,
                        Colors.green,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Tous Contacts',
                        '${contactsResponse!.summary.totalAllContacts}',
                        Icons.contacts,
                        Colors.blue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: contactsResponse!.realContacts.length,
              itemBuilder: (context, index) {
                final contact = contactsResponse!.realContacts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('Contact ${contact.contactId}'),
                    subtitle: Text('Distance: ${contact.distanceMeters} m'),
                    trailing: const Icon(Icons.arrow_forward),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Vue améliorée pour afficher les données PostgreSQL avec tableau structuré
  Widget _buildPostgresView(BuildContext context) {
    final contacts = postgresData!['contacts'] as List<dynamic>? ?? [];
    final totalContacts = postgresData!['total_contacts'] ?? 0;
    final zonesVisited = postgresData!['zones_visited'] as List<dynamic>? ?? [];
    final uuidFrom = patientMac ??
        postgresData!['uuid_from'] ??
        postgresData!['mac_from'] ??
        'Unknown';

    // Utiliser le widget Stateful pour gérer la sélection
    return AdminContactsViewWithSelection(
      contacts: contacts,
      totalContacts: totalContacts,
      zonesVisited: zonesVisited,
      uuidFrom: uuidFrom,
      patientMac: patientMac,
      adminId: adminId,
    );

    // Grouper les contacts par uuid_to pour calculer la durée
    final contactsByUuid = <String, List<Map<String, dynamic>>>{};
    for (final contact in contacts) {
      final uuidTo = contact['uuid_to'] ?? contact['mac_to'] ?? 'unknown';
      if (!contactsByUuid.containsKey(uuidTo)) {
        contactsByUuid[uuidTo] = [];
      }
      contactsByUuid[uuidTo]!.add(contact as Map<String, dynamic>);
    }

    // Calculer la durée pour chaque contact actif
    final activeContacts = <Map<String, dynamic>>[];
    contactsByUuid.forEach((uuidTo, contactList) {
      if (contactList.isEmpty) return;

      // Trier par timestamp
      contactList.sort((a, b) {
        final tsA = _parseDateTime(a['ts'] ?? '');
        final tsB = _parseDateTime(b['ts'] ?? '');
        return tsA.compareTo(tsB);
      });

      final firstContact = contactList.first;
      final lastContact = contactList.last;
      final firstTime = _parseDateTime(firstContact['ts'] ?? '');
      final lastTime = _parseDateTime(lastContact['ts'] ?? '');
      final durationMinutes = lastTime.difference(firstTime).inMinutes;

      // Créer un contact actif agrégé
      activeContacts.add({
        'uuid_to': uuidTo,
        'uuid_to_short':
            uuidTo.length > 16 ? '${uuidTo.substring(0, 16)}...' : uuidTo,
        'duration_minutes': durationMinutes,
        'duration_formatted': _formatDuration(durationMinutes),
        'start_time': firstContact['ts'],
        'end_time': lastContact['ts'],
        'zone_id': firstContact['zone_id'],
        'zone_nom':
            firstContact['zone_nom'] ?? 'Zone ${firstContact['zone_id']}',
        'zone_emplacement': firstContact['zone_emplacement'] ?? '',
        'distance_m': firstContact['distance_m'] ?? 0,
        'rssi': firstContact['rssi'],
        'contact_count': contactList.length,
        'environmental_data': firstContact['environmental_data'] ?? {},
        'contacts': contactList,
      });
    });

    // Trier par durée décroissante
    activeContacts.sort((a, b) =>
        (b['duration_minutes'] as int).compareTo(a['duration_minutes'] as int));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts du Patient'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // TODO: Implémenter filtres
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Header avec résumé
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue[50],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'UUID Patient: ${uuidFrom.length > 32 ? "${uuidFrom.substring(0, 32)}..." : uuidFrom}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'Contacts Actifs',
                        '$totalContacts',
                        Icons.people,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Zones Visitées',
                        '${zonesVisited.length}',
                        Icons.location_on,
                        Colors.green,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Contacts Uniques',
                        '${activeContacts.length}',
                        Icons.person_outline,
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
                if (zonesVisited.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Zones: ${zonesVisited.join(", ")}',
                    style: TextStyle(color: Colors.grey[700], fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          // Tableau des contacts actifs
          Expanded(
            child: activeContacts.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.info_outline, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'Aucun contact actif trouvé',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        headingRowColor:
                            WidgetStateProperty.all(Colors.blue[50]),
                        columns: const [
                          DataColumn(
                              label: Text('Contact',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('Durée',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('Zone',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('Distance',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('Température',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('Humidité',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('CO2',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('PM2.5',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(
                              label: Text('Heure Contact',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: activeContacts.map((contact) {
                          final envData = contact['environmental_data']
                                  as Map<String, dynamic>? ??
                              {};
                          final temp = envData['temp'] ?? 'N/A';
                          final humi = envData['humi'] ?? 'N/A';
                          final co2 = envData['co2'] ?? 'N/A';
                          final pm25 = envData['pm25'] ?? 'N/A';
                          final startTime =
                              contact['start_time'] as String? ?? '';
                          final zoneNom =
                              contact['zone_nom'] as String? ?? 'N/A';

                          return DataRow(
                            cells: [
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: Tooltip(
                                    message: contact['uuid_to'] as String,
                                    child: Text(
                                      contact['uuid_to_short'] as String,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: Text(
                                    contact['duration_formatted'] as String,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: (contact['duration_minutes']
                                                  as int) >=
                                              2
                                          ? Colors.orange
                                          : Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(zoneNom,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w500)),
                                      if ((contact['zone_emplacement']
                                                  as String?) !=
                                              null &&
                                          (contact['zone_emplacement']
                                                  as String)
                                              .isNotEmpty)
                                        Text(
                                          contact['zone_emplacement'] as String,
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey[600]),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: Text(
                                    '${(contact['distance_m'] as num?)?.toStringAsFixed(1) ?? 'N/A'} m',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: _buildEnvCell(
                                    temp is num
                                        ? '${temp.toStringAsFixed(1)}°C'
                                        : temp.toString(),
                                    _getTempColor(temp),
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: _buildEnvCell(
                                    humi is num
                                        ? '${humi.toStringAsFixed(0)}%'
                                        : humi.toString(),
                                    _getHumiColor(humi),
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: _buildEnvCell(
                                    co2 is num
                                        ? '${co2.toInt()} ppm'
                                        : co2.toString(),
                                    _getCO2Color(co2),
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: _buildEnvCell(
                                    pm25 is num
                                        ? '${pm25.toInt()} µg/m³'
                                        : pm25.toString(),
                                    _getPM25Color(pm25),
                                  ),
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: Text(
                                    _formatDateTime(startTime),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnvCell(String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }

  Color _getTempColor(dynamic temp) {
    if (temp is! num) return Colors.grey;
    if (temp < 18) return Colors.blue;
    if (temp > 26) return Colors.red;
    return Colors.green;
  }

  Color _getHumiColor(dynamic humi) {
    if (humi is! num) return Colors.grey;
    if (humi < 30 || humi > 70) return Colors.orange;
    return Colors.green;
  }

  Color _getCO2Color(dynamic co2) {
    if (co2 is! num) return Colors.grey;
    if (co2 > 1000) return Colors.red;
    if (co2 > 800) return Colors.orange;
    return Colors.green;
  }

  Color _getPM25Color(dynamic pm25) {
    if (pm25 is! num) return Colors.grey;
    if (pm25 > 50) return Colors.red;
    if (pm25 > 25) return Colors.orange;
    return Colors.green;
  }

  void _showContactDetails(BuildContext context, Map<String, dynamic> contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Détails du Contact'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Contact ID', contact['uuid_to_short'] as String),
              _buildDetailRow(
                  'Durée totale', contact['duration_formatted'] as String),
              _buildDetailRow('Nombre de pings', '${contact['contact_count']}'),
              _buildDetailRow('Zone', contact['zone_nom'] as String),
              if ((contact['zone_emplacement'] as String?) != null)
                _buildDetailRow(
                    'Emplacement', contact['zone_emplacement'] as String),
              _buildDetailRow('Distance moyenne',
                  '${(contact['distance_m'] as num?)?.toStringAsFixed(2) ?? 'N/A'} m'),
              if (contact['rssi'] != null)
                _buildDetailRow('RSSI', '${contact['rssi']} dBm'),
              _buildDetailRow('Heure début',
                  _formatDateTime(contact['start_time'] as String? ?? '')),
              _buildDetailRow('Heure fin',
                  _formatDateTime(contact['end_time'] as String? ?? '')),
              const Divider(),
              const Text('Conditions Environnementales',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final envData =
                      Map<String, dynamic>.from(
                          (contact['environmental_data'] as Map?) ?? {});
                  if (envData == null) {
                    return const Text(
                        'Données environnementales non disponibles',
                        style: TextStyle(fontStyle: FontStyle.italic));
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow(
                          'Température',
                          envData['temp'] != null
                              ? '${envData['temp']}°C'
                              : 'N/A'),
                      _buildDetailRow(
                          'Humidité',
                          envData['humi'] != null
                              ? '${envData['humi']}%'
                              : 'N/A'),
                      _buildDetailRow(
                          'CO2',
                          envData['co2'] != null
                              ? '${envData['co2']} ppm'
                              : 'N/A'),
                      _buildDetailRow(
                          'PM2.5',
                          envData['pm25'] != null
                              ? '${envData['pm25']} µg/m³'
                              : 'N/A'),
                      if (envData['ts'] != null)
                        _buildDetailRow('Mesure prise à',
                            _formatDateTime(envData['ts'] as String)),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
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
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  DateTime _parseDateTime(String dateStr) {
    try {
      return DateTime.parse(dateStr);
    } catch (e) {
      return DateTime.now();
    }
  }

  String _formatDateTime(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy HH:mm:ss').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) {
      return '$minutes min';
    }
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) {
      return '$hours h';
    }
    return '$hours h $mins min';
  }
}
