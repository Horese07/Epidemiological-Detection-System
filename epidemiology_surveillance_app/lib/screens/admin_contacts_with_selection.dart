import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import '../config/app_config.dart';

/// Widget Stateful pour gérer la sélection de contacts et créer des alertes
class AdminContactsViewWithSelection extends StatefulWidget {
  final List<dynamic> contacts;
  final int totalContacts;
  final List<dynamic> zonesVisited;
  final String uuidFrom;
  final String? patientMac;
  final String? adminId;

  const AdminContactsViewWithSelection({
    super.key,
    required this.contacts,
    required this.totalContacts,
    required this.zonesVisited,
    required this.uuidFrom,
    this.patientMac,
    this.adminId,
  });

  @override
  State<AdminContactsViewWithSelection> createState() =>
      _AdminContactsViewWithSelectionState();
}

class _AdminContactsViewWithSelectionState
    extends State<AdminContactsViewWithSelection> {
  final Set<String> _selectedContactUuids = {};
  late final List<Map<String, dynamic>> _activeContacts;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  String _selectedPathogen = 'COVID-19';
  String _selectedSeverity = 'moderate';
  bool _isSubmitting = false;
  bool _alertSheetAutoOpened = false;
  bool _patientMarkedPositive = false;
  bool _isMarkingPositive = false;
  final _notesController = TextEditingController();
  String _patientPathogen = 'COVID-19';
  static const List<String> _pathogenOptions = [
    'COVID-19',
    'Grippe',
    'Tuberculose',
    'Variole',
    'Autre'
  ];
  static const List<Map<String, String>> _severityOptions = [
    {'label': 'Faible', 'value': 'low'},
    {'label': 'Modéré', 'value': 'moderate'},
    {'label': 'Élevé', 'value': 'high'},
    {'label': 'Critique', 'value': 'critical'},
  ];

  @override
  void initState() {
    super.initState();
    _activeContacts = _buildActiveContacts();
    _selectedContactUuids.addAll(
      _activeContacts.map((contact) => contact['uuid_to'] as String),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Calculer le niveau de risque basé sur durée, distance et conditions environnementales
  String _calculateRiskLevel(Map<String, dynamic> contact) {
    final duration = contact['duration_minutes'] as int? ?? 0;
    final distance = contact['distance_m'] as num? ?? 0.0;
    final envData =
        Map<String, dynamic>.from(
            (contact['environmental_data'] as Map?) ?? {});
    final co2 = envData['co2'] as num?;
    final pm25 = envData['pm25'] as num?;

    int riskScore = 0;

    // Durée : plus long = plus risqué
    if (duration >= 30) {
      riskScore += 3;
    } else if (duration >= 15) {
      riskScore += 2;
    } else if (duration >= 5) {
      riskScore += 1;
    }

    // Distance : plus proche = plus risqué
    if (distance <= 0.5) {
      riskScore += 3;
    } else if (distance <= 1.0) {
      riskScore += 2;
    } else if (distance <= 1.5) {
      riskScore += 1;
    }

    // Conditions environnementales : mauvaise qualité d'air = plus risqué
    if (co2 != null && co2 > 1000) {
      riskScore += 2;
    } else if (co2 != null && co2 > 800) {
      riskScore += 1;
    }

    if (pm25 != null && pm25 > 50) {
      riskScore += 2;
    } else if (pm25 != null && pm25 > 25) {
      riskScore += 1;
    }

    // Déterminer le niveau de risque
    if (riskScore >= 6) return 'high';
    if (riskScore >= 3) return 'moderate';
    return 'low';
  }

  List<Map<String, dynamic>> _buildActiveContacts() {
    final contactsByUuid = <String, List<Map<String, dynamic>>>{};
    for (final contact in widget.contacts) {
      final mapped = Map<String, dynamic>.from(contact as Map<String, dynamic>);
      final uuidTo = mapped['uuid_to'] ?? mapped['mac_to'] ?? 'unknown';
      contactsByUuid.putIfAbsent(uuidTo, () => []);
      contactsByUuid[uuidTo]!.add(mapped);
    }

    final activeContacts = <Map<String, dynamic>>[];

    contactsByUuid.forEach((uuidTo, contactList) {
      if (contactList.isEmpty) return;

      contactList.sort((a, b) {
        final tsA = _parseDateTime(a['ts'] ?? '');
        final tsB = _parseDateTime(b['ts'] ?? '');
        return tsA.compareTo(tsB);
      });

      final firstContact = contactList.first;
      final lastContact = contactList.last;
      final firstTime = _parseDateTime(firstContact['ts'] ?? '');
      final lastTime = _parseDateTime(lastContact['ts'] ?? '');
      final durationMinutes = lastTime.difference(firstTime).inMinutes.abs();

      final Map<String, dynamic> envData =
          Map<String, dynamic>.from(
              (firstContact['environmental_data'] as Map?) ?? {});

      activeContacts.add({
        'uuid_to': uuidTo,
        'uuid_to_short':
            uuidTo.length > 16 ? '${uuidTo.substring(0, 16)}...' : uuidTo,
        'duration_minutes': durationMinutes,
        'duration_formatted': _formatDuration(durationMinutes),
        'start_time': firstContact['ts'],
        'end_time': lastContact['ts'],
        'zone_id': firstContact['zone_id'],
        'zone_nom': firstContact['zone_nom'] ?? 'Zone ${firstContact['zone_id']}',
        'zone_emplacement': firstContact['zone_emplacement'] ?? '',
        'distance_m': firstContact['distance_m'] ?? 0,
        'rssi': firstContact['rssi'],
        'contact_count': contactList.length,
        'environmental_data': envData,
        'risk_level': _calculateRiskLevel({
          'duration_minutes': durationMinutes,
          'distance_m': firstContact['distance_m'] ?? 0,
          'environmental_data': envData,
        }),
      });
    });

    activeContacts.sort((a, b) =>
        (b['duration_minutes'] as int).compareTo(a['duration_minutes'] as int));

    return activeContacts;
  }

  void _maybeOpenAlertSheet() {
    if (!_patientMarkedPositive ||
        _alertSheetAutoOpened ||
        _selectedContactUuids.isEmpty ||
        !mounted) {
      return;
    }
    _alertSheetAutoOpened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _createAlertForSelected();
      }
    });
  }

  Future<void> _submitAlerts(BuildContext sheetContext) async {
    final messenger = ScaffoldMessenger.of(context);
    if (widget.adminId == null || widget.adminId!.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
              'Admin non authentifié. Réauthentifiez le QR admin pour envoyer une alerte.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_selectedContactUuids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sélectionnez au moins un contact'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ));

      await dio.post(
        '/api/admin/alerts/create',
        data: {
          'patient_hash': widget.uuidFrom,
          'title': _titleController.text.trim(),
          'message': _messageController.text.trim(),
          'disease_name': _selectedPathogen,
          'severity': _selectedSeverity,
          'target_hashes': _selectedContactUuids.toList(),
          'admin_id': widget.adminId,
        },
      );

      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Alertes chiffrées envoyées avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      }
      if (sheetContext.mounted) {
        Navigator.of(sheetContext).maybePop();
      }
      _titleController.clear();
      _messageController.clear();
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _markPatientPositive() async {
    final messenger = ScaffoldMessenger.of(context);
    if (widget.adminId == null || widget.adminId!.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content:
              Text('Impossible d’enregistrer: QR admin requis pour signer l’action.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isMarkingPositive = true);

    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: AppConfig.getApiBaseUrl(isIOS: false),
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
        ),
      );

      await dio.post(
        '/api/admin/patients/positifs',
        data: {
          'uuid_bracelet': widget.uuidFrom,
          'admin_id': widget.adminId,
          'maladie': _patientPathogen,
          'statut': 'actif',
          'notes': _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          'date_detection': DateTime.now().toIso8601String(),
          'date_test_positif': DateTime.now().toIso8601String(),
        },
      );

      if (mounted) {
        setState(() => _patientMarkedPositive = true);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
                'Patient marqué positif (${_patientPathogen.toUpperCase()})'),
            backgroundColor: Colors.green,
          ),
        );
      }
      _maybeOpenAlertSheet();
    } on DioException catch (e) {
      final detail = e.response?.data?['detail'] ?? e.message;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Échec de l’enregistrement: $detail'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isMarkingPositive = false);
      }
    }
  }

  DateTime _parseDateTime(String dateStr) {
    try {
      return DateTime.parse(dateStr);
    } catch (e) {
      return DateTime.now();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Grouper les contacts par uuid_to pour calculer la durée
    final contactsByUuid = <String, List<Map<String, dynamic>>>{};
    for (final contact in widget.contacts) {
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
        'risk_level': _calculateRiskLevel({
          'duration_minutes': durationMinutes,
          'distance_m': firstContact['distance_m'] ?? 0,
          'environmental_data': firstContact['environmental_data'] ?? {},
        }),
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
          if (_selectedContactUuids.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.warning),
              tooltip: 'Créer une alerte pour les contacts sélectionnés',
              onPressed: _createAlertForSelected,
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
                  'UUID Patient: ${widget.uuidFrom.length > 32 ? "${widget.uuidFrom.substring(0, 32)}..." : widget.uuidFrom}',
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
                        '${widget.totalContacts}',
                        Icons.people,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Zones Visitées',
                        '${widget.zonesVisited.length}',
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
                if (widget.zonesVisited.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Zones: ${widget.zonesVisited.join(", ")}',
                    style: TextStyle(color: Colors.grey[700], fontSize: 12),
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  color: _patientMarkedPositive
                      ? Colors.green.withValues(alpha: 0.08)
                      : Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _patientMarkedPositive
                                  ? Icons.verified
                                  : Icons.health_and_safety,
                              color: _patientMarkedPositive
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _patientMarkedPositive
                                  ? 'Patient déjà marqué positif'
                                  : 'Déclarer ce patient positif',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _patientPathogen,
                          decoration: const InputDecoration(
                            labelText: 'Type de pathogène',
                            border: OutlineInputBorder(),
                          ),
                          items: _pathogenOptions
                              .map(
                                (option) => DropdownMenuItem(
                                  value: option,
                                  child: Text(option),
                                ),
                              )
                              .toList(),
                          onChanged: _patientMarkedPositive
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _patientPathogen = value);
                                  }
                                },
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _notesController,
                          enabled: !_patientMarkedPositive,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Notes / symptômes observés (optionnel)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _patientMarkedPositive || _isMarkingPositive
                                ? null
                                : _markPatientPositive,
                            icon: _isMarkingPositive
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.verified_user),
                            label: Text(_patientMarkedPositive
                                ? 'Patient déjà enregistré'
                                : 'Enregistrer comme positif'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_selectedContactUuids.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '${_selectedContactUuids.length} contact(s) sélectionné(s)',
                        style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: _patientMarkedPositive
                            ? _createAlertForSelected
                            : () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enregistrez d’abord le patient comme positif pour pouvoir générer des alertes.',
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.warning, size: 18),
                        label: const Text('Créer une alerte'),
                        style: TextButton.styleFrom(
                            backgroundColor: Colors.orange[100]),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          // Tableau des contacts actifs avec sélection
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
                              label: SizedBox(
                                  width: 50,
                                  child: Text('✓',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold)))),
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
                              label: Text('Risque',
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
                          final uuidTo = contact['uuid_to'] as String;
                          final isSelected =
                              _selectedContactUuids.contains(uuidTo);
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
                          final riskLevel =
                              contact['risk_level'] as String? ?? 'low';

                          Color riskColor;
                          String riskLabel;
                          switch (riskLevel) {
                            case 'high':
                              riskColor = Colors.red;
                              riskLabel = 'Élevé';
                              break;
                            case 'moderate':
                              riskColor = Colors.orange;
                              riskLabel = 'Modéré';
                              break;
                            default:
                              riskColor = Colors.green;
                              riskLabel = 'Faible';
                          }

                          return DataRow(
                            selected: isSelected,
                            onSelectChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedContactUuids.add(uuidTo);
                                } else {
                                  _selectedContactUuids.remove(uuidTo);
                                }
                              });
                              _maybeOpenAlertSheet();
                            },
                            cells: [
                              DataCell(
                                Checkbox(
                                  value: isSelected,
                                  onChanged: (value) {
                                    setState(() {
                                      if (value == true) {
                                        _selectedContactUuids.add(uuidTo);
                                      } else {
                                        _selectedContactUuids.remove(uuidTo);
                                      }
                                    });
                                    _maybeOpenAlertSheet();
                                  },
                                ),
                              ),
                              DataCell(
                                GestureDetector(
                                  onTap: () =>
                                      _showContactDetails(context, contact),
                                  child: Tooltip(
                                    message: uuidTo,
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
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: riskColor.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: riskColor, width: 1),
                                    ),
                                    child: Text(
                                      riskLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: riskColor,
                                      ),
                                    ),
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

  Widget _buildEnvCell(String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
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
              _buildDetailRow('Niveau de risque',
                  contact['risk_level'] as String? ?? 'low'),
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

  void _createAlertForSelected() {
    if (!_patientMarkedPositive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Veuillez enregistrer le patient comme positif avant de créer une alerte.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedContactUuids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sélectionnez au moins un contact avant de créer une alerte.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _alertSheetAutoOpened = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber, color: Colors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_selectedContactUuids.length} code(s) QR ciblé(s)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _selectedContactUuids
                        .map(
                          (uuid) => InputChip(
                            label: Text(_shortHash(uuid)),
                            onDeleted: () {
                              setState(() {
                                _selectedContactUuids.remove(uuid);
                              });
                              if (_selectedContactUuids.isEmpty) {
                                Navigator.of(sheetContext).maybePop();
                              }
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Titre de l’alerte',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Le titre est obligatoire';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _messageController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Contenu / instructions',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Le contenu est obligatoire';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSeverity,
                    decoration: const InputDecoration(
                      labelText: 'Niveau de risque',
                      border: OutlineInputBorder(),
                    ),
                    items: _severityOptions
                        .map(
                          (option) => DropdownMenuItem(
                            value: option['value'],
                            child: Text(option['label']!),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedSeverity = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedPathogen,
                    decoration: const InputDecoration(
                      labelText: 'Type de pathogène',
                      border: OutlineInputBorder(),
                    ),
                    items: _pathogenOptions
                        .map(
                          (label) => DropdownMenuItem(
                            value: label,
                            child: Text(label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedPathogen = value);
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          _isSubmitting ? null : () => _submitAlerts(sheetContext),
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.lock),
                      label: Text(
                        _isSubmitting
                            ? 'Envoi en cours...'
                            : 'Envoyer les alertes chiffrées',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[700],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _shortHash(String value) {
    if (value.length <= 12) return value;
    return '${value.substring(0, 6)}...${value.substring(value.length - 4)}';
  }
}
