import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import 'admin_contacts_with_selection.dart';

/// Écran de création d'alertes chiffrées pour des contacts spécifiques
class AdminCreateAlertScreen extends StatefulWidget {
  final String adminId;
  final List<String>? preSelectedContacts;
  final String? patientUuid;

  const AdminCreateAlertScreen({
    super.key,
    required this.adminId,
    this.preSelectedContacts,
    this.patientUuid,
  });

  @override
  State<AdminCreateAlertScreen> createState() => _AdminCreateAlertScreenState();
}

class AdminCreateAlertScreenWithContacts extends StatefulWidget {
  final String patientUuid;
  final List<String> selectedContactUuids;
  final List<dynamic> contacts;

  const AdminCreateAlertScreenWithContacts({
    super.key,
    required this.patientUuid,
    required this.selectedContactUuids,
    required this.contacts,
  });

  @override
  State<AdminCreateAlertScreenWithContacts> createState() =>
      _AdminCreateAlertScreenWithContactsState();
}

class _AdminCreateAlertScreenWithContactsState
    extends State<AdminCreateAlertScreenWithContacts> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  String _selectedDisease = 'COVID-19';
  final String _selectedSeverity = 'moderate';
  final Map<String, String> _contactRiskLevels = {}; // UUID -> risk level
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Calculer le niveau de risque pour chaque contact sélectionné
    _calculateRiskLevels();
  }

  void _calculateRiskLevels() {
    // Grouper les contacts par UUID
    final contactsByUuid = <String, List<Map<String, dynamic>>>{};
    for (final contact in widget.contacts) {
      final uuidTo = contact['uuid_to'] ?? contact['mac_to'] ?? 'unknown';
      if (widget.selectedContactUuids.contains(uuidTo)) {
        if (!contactsByUuid.containsKey(uuidTo)) {
          contactsByUuid[uuidTo] = [];
        }
        contactsByUuid[uuidTo]!.add(contact as Map<String, dynamic>);
      }
    }

    // Calculer le risque pour chaque contact
    contactsByUuid.forEach((uuidTo, contactList) {
      if (contactList.isEmpty) return;

      contactList.sort((a, b) {
        final tsA = DateTime.parse(a['ts'] ?? '');
        final tsB = DateTime.parse(b['ts'] ?? '');
        return tsA.compareTo(tsB);
      });

      final firstContact = contactList.first;
      final firstTime = DateTime.parse(firstContact['ts'] ?? '');
      final lastTime = DateTime.parse(contactList.last['ts'] ?? '');
      final durationMinutes = lastTime.difference(firstTime).inMinutes;
      final distance = firstContact['distance_m'] as num? ?? 0.0;
      final envData =
          Map<String, dynamic>.from(
              (firstContact['environmental_data'] as Map?) ?? {});

      final riskLevel = _calculateRiskLevel(durationMinutes, distance, envData);
      _contactRiskLevels[uuidTo] = riskLevel;
    });
  }

  String _calculateRiskLevel(
      int duration, num distance, Map<String, dynamic> envData) {
    final co2 = envData['co2'] as num?;
    final pm25 = envData['pm25'] as num?;

    int riskScore = 0;

    // Durée : plus long = plus risqué
    if (duration >= 30) {
      riskScore += 3;
    } else if (duration >= 15)
      riskScore += 2;
    else if (duration >= 5) riskScore += 1;

    // Distance : plus proche = plus risqué
    if (distance <= 0.5) {
      riskScore += 3;
    } else if (distance <= 1.0)
      riskScore += 2;
    else if (distance <= 1.5) riskScore += 1;

    // Conditions environnementales
    if (co2 != null && co2 > 1000) {
      riskScore += 2;
    } else if (co2 != null && co2 > 800) riskScore += 1;

    if (pm25 != null && pm25 > 50) {
      riskScore += 2;
    } else if (pm25 != null && pm25 > 25) riskScore += 1;

    if (riskScore >= 6) return 'high';
    if (riskScore >= 3) return 'moderate';
    return 'low';
  }

  Future<void> _createAndSendAlert() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.selectedContactUuids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun contact sélectionné'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final dio = Dio(BaseOptions(
        baseUrl: AppConfig.getApiBaseUrl(isIOS: false),
        connectTimeout: const Duration(seconds: 30),
      ));

      // Grouper les contacts par niveau de risque
      final contactsByRisk = <String, List<String>>{
        'high': [],
        'moderate': [],
        'low': [],
      };

      for (final uuid in widget.selectedContactUuids) {
        final riskLevel = _contactRiskLevels[uuid] ?? 'low';
        contactsByRisk[riskLevel]!.add(uuid);
      }

      int totalAlertsCreated = 0;

      // Créer une alerte pour chaque niveau de risque avec le message approprié
      for (final entry in contactsByRisk.entries) {
        if (entry.value.isEmpty) continue;

        final riskLevel = entry.key;
        final riskLabel = riskLevel == 'high'
            ? 'élevé'
            : (riskLevel == 'moderate' ? 'modéré' : 'faible');

        final alertData = {
          'patient_hash': widget.patientUuid,
          'title': _titleController.text.trim(),
          'message':
              '${_messageController.text.trim()}\n\nNiveau de risque: $riskLabel',
          'disease_name': _selectedDisease,
          'severity': riskLevel, // Utiliser le niveau de risque calculé
          'target_hashes': entry.value,
          'admin_id': 'ADMIN_001', // TODO: Récupérer l'ID admin réel
        };

        final response = await dio.post(
          '/api/admin/alerts/create',
          data: alertData,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          totalAlertsCreated += entry.value.length;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '$totalAlertsCreated alerte(s) créée(s) et diffusée(s) avec succès!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Revenir à l'écran précédent
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer une Alerte'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Info patient
                    Card(
                      color: Colors.blue[50],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Patient Source:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              widget.patientUuid.length > 32
                                  ? '${widget.patientUuid.substring(0, 32)}...'
                                  : widget.patientUuid,
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${widget.selectedContactUuids.length} contact(s) sélectionné(s)',
                              style: TextStyle(
                                  color: Colors.blue[700],
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Titre de l'alerte
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Titre de l\'alerte',
                        hintText: 'Ex: Contact avec cas positif',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Entrez un titre';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Message de l'alerte
                    TextFormField(
                      controller: _messageController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Message de l\'alerte',
                        hintText: 'Détails de l\'alerte...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.message),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Entrez un message';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Maladie
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDisease,
                      decoration: const InputDecoration(
                        labelText: 'Maladie',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.bug_report),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'COVID-19', child: Text('COVID-19')),
                        DropdownMenuItem(
                            value: 'Grippe', child: Text('Grippe')),
                        DropdownMenuItem(value: 'Autre', child: Text('Autre')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedDisease = value!;
                        });
                      },
                    ),

                    const SizedBox(height: 24),

                    // Liste des contacts avec niveaux de risque
                    const Text(
                      'Contacts Sélectionnés (avec niveaux de risque calculés)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 300,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        itemCount: widget.selectedContactUuids.length,
                        itemBuilder: (context, index) {
                          final uuid = widget.selectedContactUuids[index];
                          final riskLevel = _contactRiskLevels[uuid] ?? 'low';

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

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: riskColor,
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text(
                              uuid.length > 16
                                  ? '${uuid.substring(0, 16)}...'
                                  : uuid,
                              style: const TextStyle(fontSize: 12),
                            ),
                            subtitle: Text('Niveau de risque: $riskLabel'),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: riskColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: riskColor, width: 1),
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
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Bouton de création
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _createAndSendAlert,
                      icon: const Icon(Icons.send),
                      label:
                          const Text('Créer et Diffuser les Alertes Chiffrées'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: Colors.orange[700],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _AdminCreateAlertScreenState extends State<AdminCreateAlertScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _patientHashController = TextEditingController();

  String _selectedDisease = 'COVID-19';
  String _selectedSeverity = 'moderate';
  List<String> _selectedContactHashes = [];
  bool _selectAllContacts = false;
  bool _isLoading = false;

  List<Map<String, dynamic>> _availableContacts = [];

  @override
  void initState() {
    super.initState();
    // Si des contacts sont présélectionnés, les charger
    if (widget.preSelectedContacts != null &&
        widget.preSelectedContacts!.isNotEmpty) {
      _selectedContactHashes = List<String>.from(widget.preSelectedContacts!);
      if (widget.patientUuid != null) {
        _patientHashController.text = widget.patientUuid!;
      }
      _loadPatientContacts();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _patientHashController.dispose();
    super.dispose();
  }

  Future<void> _loadPatientContacts() async {
    final patientHash = _patientHashController.text.trim();
    if (patientHash.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final dio = Dio(BaseOptions(
        baseUrl: AppConfig.getApiBaseUrl(isIOS: false),
        connectTimeout: const Duration(seconds: 30),
      ));

      final response = await dio.get(
        '/api/bracelet/contacts/$patientHash',
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final realContacts = data['real_contacts'] as List? ?? [];

        setState(() {
          _availableContacts = realContacts
              .map((c) => {
                    'to_hash': c['to_hash'],
                    'contact_id': c.get('contact_id', ''),
                    'duration_minutes': c.get('duration_minutes', 0),
                    'distance': c.get('avg_distance', 0),
                  })
              .toList();
          // Pré-sélectionner si fourni
          if (widget.preSelectedContacts != null) {
            _selectedContactHashes =
                List<String>.from(widget.preSelectedContacts!);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _createAndSendAlert() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedContactHashes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sélectionnez au moins un contact'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final dio = Dio(BaseOptions(
        baseUrl: AppConfig.getApiBaseUrl(isIOS: false),
        connectTimeout: const Duration(seconds: 30),
      ));

      final alertData = {
        'patient_hash': _patientHashController.text.trim(),
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        'disease_name': _selectedDisease,
        'severity': _selectedSeverity,
        'target_hashes': _selectedContactHashes,
        'admin_id': widget.adminId,
      };

      final response = await dio.post(
        '/api/admin/alerts/create',
        data: alertData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Alerte créée et diffusée avec succès!'),
              backgroundColor: Colors.green,
            ),
          );

          // Réinitialiser le formulaire
          _titleController.clear();
          _messageController.clear();
          _patientHashController.clear();
          _selectedContactHashes.clear();
          _availableContacts.clear();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer une Alerte'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Patient Hash
                    TextFormField(
                      controller: _patientHashController,
                      decoration: const InputDecoration(
                        labelText: 'Hash du Patient',
                        hintText: 'Entrez le from_hash du patient',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Entrez le hash du patient';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _loadPatientContacts,
                      icon: const Icon(Icons.search),
                      label: const Text('Charger les Contacts'),
                    ),

                    const SizedBox(height: 24),

                    // Titre de l'alerte
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Titre de l\'alerte',
                        hintText: 'Ex: Contact avec cas positif',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Entrez un titre';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Message de l'alerte
                    TextFormField(
                      controller: _messageController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Message de l\'alerte',
                        hintText: 'Détails de l\'alerte...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.message),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Entrez un message';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Maladie
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDisease,
                      decoration: const InputDecoration(
                        labelText: 'Maladie',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.bug_report),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'COVID-19', child: Text('COVID-19')),
                        DropdownMenuItem(
                            value: 'Grippe', child: Text('Grippe')),
                        DropdownMenuItem(value: 'Autre', child: Text('Autre')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedDisease = value!;
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // Gravité
                    DropdownButtonFormField<String>(
                      initialValue: _selectedSeverity,
                      decoration: const InputDecoration(
                        labelText: 'Gravité',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.warning),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('Faible')),
                        DropdownMenuItem(
                            value: 'moderate', child: Text('Modérée')),
                        DropdownMenuItem(value: 'high', child: Text('Élevée')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedSeverity = value!;
                        });
                      },
                    ),

                    const SizedBox(height: 24),

                    // Sélection des contacts
                    if (_availableContacts.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Contacts Disponibles (${_availableContacts.length})',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _selectAllContacts = !_selectAllContacts;
                                if (_selectAllContacts) {
                                  _selectedContactHashes = _availableContacts
                                      .map((c) => c['to_hash'] as String)
                                      .toList();
                                } else {
                                  _selectedContactHashes.clear();
                                }
                              });
                            },
                            icon: Icon(_selectAllContacts
                                ? Icons.check_box
                                : Icons.check_box_outline_blank),
                            label: Text(_selectAllContacts
                                ? 'Tout désélectionner'
                                : 'Tout sélectionner'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListView.builder(
                          itemCount: _availableContacts.length,
                          itemBuilder: (context, index) {
                            final contact = _availableContacts[index];
                            final toHash = contact['to_hash'] as String;
                            final isSelected =
                                _selectedContactHashes.contains(toHash);

                            return CheckboxListTile(
                              title: Text('Contact ${contact['contact_id']}'),
                              subtitle: Text(
                                'Durée: ${contact['duration_minutes']} min, Distance: ${contact['distance']} m',
                                style: const TextStyle(fontSize: 12),
                              ),
                              value: isSelected,
                              onChanged: (value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedContactHashes.add(toHash);
                                  } else {
                                    _selectedContactHashes.remove(toHash);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_selectedContactHashes.length} contact(s) sélectionné(s)',
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ] else
                      Card(
                        color: Colors.grey[100],
                        child: const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: Text(
                              'Aucun contact disponible.\nChargez d\'abord les contacts du patient.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Bouton de création
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _createAndSendAlert,
                      icon: const Icon(Icons.send),
                      label: const Text('Créer et Diffuser l\'Alerte'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: Colors.orange[700],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
