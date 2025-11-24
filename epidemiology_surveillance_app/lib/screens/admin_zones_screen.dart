import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';

class AdminZonesScreen extends StatefulWidget {
  final String adminId;

  const AdminZonesScreen({super.key, required this.adminId});

  @override
  State<AdminZonesScreen> createState() => _AdminZonesScreenState();
}

class _AdminZonesScreenState extends State<AdminZonesScreen> {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.getApiBaseUrl(isIOS: false),
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  bool _isLoadingSummary = true;
  bool _isLoadingMeasures = false;
  bool _hasError = false;
  String? _errorMessage;
  int _timeWindow = 30;
  Timer? _autoRefreshTimer;

  List<Map<String, dynamic>> _zones = [];
  Map<String, dynamic>? _selectedZone;
  List<Map<String, dynamic>> _zoneMeasures = [];

  @override
  void initState() {
    super.initState();
    _loadSummary(initial: true);
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _loadSummary(autoRefresh: true);
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSummary({bool initial = false, bool autoRefresh = false}) async {
    if (!autoRefresh) {
      setState(() {
        _isLoadingSummary = true;
        _hasError = false;
        _errorMessage = null;
      });
    }
    try {
      final response = await _dio.get(
        '/api/admin/zones/summary',
        queryParameters: {'time_window': _timeWindow},
      );
      final zonesRaw = response.data['zones'] as List<dynamic>? ?? [];
      final zones = zonesRaw.map((z) => Map<String, dynamic>.from(z as Map)).toList();
      setState(() {
        _zones = zones;
        if (initial || _selectedZone == null && zones.isNotEmpty) {
          _selectedZone = zones.isNotEmpty ? zones.first : null;
        } else if (_selectedZone != null) {
          _selectedZone = zones.firstWhere(
            (z) => z['zone_id'] == _selectedZone!['zone_id'],
            orElse: () => zones.isNotEmpty ? zones.first : _selectedZone!,
          );
        }
        _isLoadingSummary = false;
      });
      if (_selectedZone != null) {
        await _loadMeasures(_selectedZone!['zone_id'] as int);
      } else {
        setState(() => _zoneMeasures = []);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingSummary = false;
          _hasError = true;
          _errorMessage = e.toString();
        });
      }
    }
  }

  Future<void> _loadMeasures(int zoneId) async {
    setState(() {
      _isLoadingMeasures = true;
      _zoneMeasures = [];
    });
    try {
      final response = await _dio.get(
        '/api/admin/zones/$zoneId/measures',
        queryParameters: {'limit': 60},
      );
      final measuresRaw = response.data['measures'] as List<dynamic>? ?? [];
      setState(() {
        _zoneMeasures =
            measuresRaw.map((m) => Map<String, dynamic>.from(m as Map)).toList();
        _isLoadingMeasures = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMeasures = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de charger les mesures : $e')),
        );
      }
    }
  }

  Color _crowdLevelColor(String level) {
    switch (level) {
      case 'critique':
        return Colors.red;
      case 'élevé':
        return Colors.orange;
      case 'modéré':
        return Colors.amber;
      case 'faible':
        return Colors.lightGreen;
      default:
        return Colors.grey;
    }
  }

  List<FlSpot> _buildSpots(String field) {
    final List<FlSpot> spots = [];
    for (var i = 0; i < _zoneMeasures.length; i++) {
      final measure = _zoneMeasures[i];
      final value = (measure[field] as num?)?.toDouble();
      if (value != null) {
        spots.add(FlSpot(i.toDouble(), value));
      }
    }
    return spots;
  }

  Widget _buildChart() {
    if (_zoneMeasures.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Pas encore de mesures enregistrées pour cette zone.'),
        ),
      );
    }

    final tempSpots = _buildSpots('temp');
    final humiSpots = _buildSpots('humi');
    final co2Spots = _buildSpots('co2');
    final pmSpots = _buildSpots('pm25');

    return SizedBox(
      height: 260,
      child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              color: Colors.red,
              barWidth: 3,
              spots: tempSpots,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              isCurved: true,
              color: Colors.blue,
              barWidth: 3,
              spots: humiSpots,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              isCurved: true,
              color: Colors.green,
              barWidth: 2,
              spots: co2Spots,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              isCurved: true,
              color: Colors.purple,
              barWidth: 2,
              spots: pmSpots,
              dotData: const FlDotData(show: false),
            ),
          ],
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: (_zoneMeasures.length / 4).clamp(1, 10).toDouble(),
                getTitlesWidget: (value, meta) => Text('${value.toInt()}'),
              ),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 32),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zones & Anti-foule'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: () => _loadSummary(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadSummary(),
        child: _isLoadingSummary
            ? const Center(child: CircularProgressIndicator())
            : _hasError
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 60),
                      Icon(Icons.error_outline, color: Colors.red[400], size: 56),
                      const SizedBox(height: 16),
                      Text(
                        'Impossible de charger les zones',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _errorMessage ?? 'Erreur inconnue',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _loadSummary(),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Réessayer'),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_zones.length} zones surveillées',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          DropdownButton<int>(
                            value: _timeWindow,
                            underline: const SizedBox.shrink(),
                            items: const [
                              DropdownMenuItem(value: 15, child: Text('15 min')),
                              DropdownMenuItem(value: 30, child: Text('30 min')),
                              DropdownMenuItem(value: 60, child: Text('60 min')),
                              DropdownMenuItem(value: 120, child: Text('2 h')),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => _timeWindow = value);
                              _loadSummary();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_zones.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Aucune mesure disponible',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Lancez le backend FastAPI (start_backend.ps1) puis exécutez '
                                  '`python generate_demo_data.py` pour alimenter la base avec des mesures de zones.',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ..._zones.map(_buildZoneCard),
                      const SizedBox(height: 16),
                      if (_selectedZone != null) _buildZoneDetails(),
                    ],
                  ),
      ),
    );
  }

  Widget _buildZoneCard(Map<String, dynamic> data) {
    final level = data['crowd_level'] as String? ?? 'vide';
    final env = Map<String, dynamic>.from(
      (data['environment'] as Map?) ?? {},
    );
    final color = _crowdLevelColor(level);
    final lastContact = data['last_contact'] != null
        ? DateTime.tryParse(data['last_contact'] as String)
        : null;

    return Card(
      color: color.withValues(alpha: 0.08),
      child: ListTile(
        title: Text(data['nom'] ?? 'Zone'),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data['emplacement'] ?? ''),
              const SizedBox(height: 4),
              Text('Personnes détectées: ${data['people_count'] ?? 0}'),
              if (lastContact != null)
                Text(
                  'Dernier contact: ${TimeOfDay.fromDateTime(lastContact).format(context)}',
                  style: const TextStyle(fontSize: 12),
                ),
              if (env.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 12,
                    children: [
                      Text('🌡️ ${_formatMetric(env['temp'])}°C'),
                      Text('💧 ${_formatMetric(env['humi'])}%'),
                      Text('CO₂ ${env['co2'] ?? '--'} ppm'),
                      Text('PM2.5 ${env['pm25'] ?? '--'} µg/m³'),
                    ],
                  ),
                ),
            ],
          ),
        ),
        trailing: Chip(
          label: Text(level.toUpperCase()),
          backgroundColor: color.withValues(alpha: 0.2),
        ),
        onTap: () {
          setState(() => _selectedZone = data);
          _loadMeasures(data['zone_id'] as int);
        },
      ),
    );
  }

  Widget _buildZoneDetails() {
    final env = Map<String, dynamic>.from(
      (_selectedZone?['environment'] as Map?) ?? {},
    );
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historique ${_selectedZone!['nom']}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (env.isNotEmpty)
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _buildEnvChip('Température', '${_formatMetric(env['temp'])} °C'),
                  _buildEnvChip('Humidité', '${_formatMetric(env['humi'])} %'),
                  _buildEnvChip('CO₂', '${env['co2'] ?? '--'} ppm'),
                  _buildEnvChip('PM2.5', '${env['pm25'] ?? '--'} µg/m³'),
                ],
              ),
            const SizedBox(height: 16),
            if (_isLoadingMeasures)
              const Center(child: CircularProgressIndicator())
            else
              _buildChart(),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvChip(String label, String value) {
    return Chip(
      avatar: const Icon(Icons.sensors, size: 16),
      label: Text('$label : $value'),
    );
  }

  String _formatMetric(dynamic value) {
    if (value == null) return '--';
    if (value is num) {
      final asDouble = value.toDouble();
      return asDouble.toStringAsFixed(asDouble.truncateToDouble() == asDouble ? 0 : 1);
    }
    return value.toString();
  }
}

