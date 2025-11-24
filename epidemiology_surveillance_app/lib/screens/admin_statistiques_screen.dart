import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../config/app_config.dart';

class AdminStatistiquesScreen extends StatefulWidget {
  final String adminId;

  const AdminStatistiquesScreen({super.key, required this.adminId});

  @override
  State<AdminStatistiquesScreen> createState() =>
      _AdminStatistiquesScreenState();
}

class _AdminStatistiquesScreenState extends State<AdminStatistiquesScreen> {
  List<dynamic> _stats = [];
  Map<String, dynamic>? _dashboardStats;
  bool _isLoading = true;
  int _days = 30;
  int _selectedChartIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    try {
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      final response = await dio.get(
        '/api/admin/dashboard/stats',
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );

      if (response.statusCode == 200 && response.data != null && mounted) {
        setState(() {
          _dashboardStats = response.data as Map<String, dynamic>;
        });
      }
    } catch (e) {
      print('❌ Erreur chargement dashboard stats: $e');
    }
  }

  Future<void> _loadStats({int? days}) async {
    setState(() {
      _isLoading = true;
      if (days != null) _days = days;
    });
    try {
      final baseUrl = AppConfig.getApiBaseUrl(isIOS: false);
      print(
          '🌐 Chargement statistiques depuis: $baseUrl/api/admin/statistiques?days=$_days');

      final dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      print(
          '📡 Envoi de la requête GET vers: $baseUrl/api/admin/statistiques?days=$_days');
      final response = await dio.get(
        '/api/admin/statistiques',
        queryParameters: {'days': _days},
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );
      print('✅ Réponse statistiques: ${response.statusCode}');
      if (response.statusCode == 200 && response.data != null && mounted) {
        final data = response.data as Map<String, dynamic>;
        print('📊 Données reçues: ${data['total']} statistiques');
        setState(() {
          _stats = (data['statistiques'] as List<dynamic>?) ?? [];
          _isLoading = false;
        });
        if (_stats.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aucune statistique dans la base de données'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      } else {
        print('⚠️ Réponse avec statut: ${response.statusCode}');
        throw Exception('Réponse invalide: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Erreur chargement stats: $e');
      print('❌ Type d\'erreur: ${e.runtimeType}');
      if (e is DioException) {
        print('❌ DioException type: ${e.type}');
        print('❌ DioException message: ${e.message}');
      }
      if (mounted) {
        setState(() => _isLoading = false);
        final errorMessage = e is DioException
            ? 'Erreur de connexion. Vérifiez que le backend est démarré sur http://localhost:8000'
            : 'Erreur: ${e.toString().length > 100 ? "${e.toString().substring(0, 100)}..." : e.toString()}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Réessayer',
              onPressed: () => _loadStats(),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Filtres
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.grey[100],
            child: Row(
              children: [
                const Text('Période: '),
                Expanded(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 7, label: Text('7j')),
                      ButtonSegment(value: 30, label: Text('30j')),
                      ButtonSegment(value: 90, label: Text('90j')),
                    ],
                    selected: {_days},
                    onSelectionChanged: (Set<int> selected) {
                      _loadStats(days: selected.first);
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    _loadStats();
                    _loadDashboardStats();
                  },
                ),
              ],
            ),
          ),
          // Onglets pour les graphiques
          if (!_isLoading && _stats.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              color: Colors.grey[50],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildChartTab(0, 'Évolution', Icons.trending_up),
                  _buildChartTab(1, 'Comparaison', Icons.bar_chart),
                  _buildChartTab(2, 'Répartition', Icons.pie_chart),
                  _buildChartTab(3, 'Tendances', Icons.area_chart),
                ],
              ),
            ),
          // Graphiques et liste
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () async {
                      await _loadStats();
                      await _loadDashboardStats();
                    },
                    child: _stats.isEmpty
                        ? const Center(child: Text('Aucune statistique'))
                        : SingleChildScrollView(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Résumé
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Résumé',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold),
                                        ),
                                        const SizedBox(height: 12),
                                        if (_stats.isNotEmpty) ...[
                                          _buildSummaryRow('Total cas positifs',
                                              '${_stats[0]['total_cas_positifs'] ?? 0}'),
                                          _buildSummaryRow('Nouveaux cas',
                                              '${_stats[0]['nouveaux_cas'] ?? 0}'),
                                          _buildSummaryRow('Cas actifs',
                                              '${_stats[0]['cas_actifs'] ?? 0}'),
                                          _buildSummaryRow('Cas guéris',
                                              '${_stats[0]['cas_gueris'] ?? 0}'),
                                          _buildSummaryRow(
                                              'Contacts identifiés',
                                              '${_stats[0]['contacts_identifies'] ?? 0}'),
                                        ],
                                        if (_dashboardStats != null) ...[
                                          const SizedBox(height: 12),
                                          const Divider(),
                                          const SizedBox(height: 12),
                                          _buildSummaryRow('Patients actifs',
                                              '${_dashboardStats!['patients_actifs'] ?? 0}'),
                                          _buildSummaryRow('Contacts à risque',
                                              '${_dashboardStats!['contacts_risque_total'] ?? 0}'),
                                          _buildSummaryRow('Alertes actives',
                                              '${_dashboardStats!['alertes_actives'] ?? 0}'),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Graphiques
                                if (_stats.isNotEmpty) ...[
                                  _buildChart(),
                                  const SizedBox(height: 16),
                                ],
                                // Liste détaillée
                                const Text(
                                  'Détails par jour',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                ..._stats.take(10).map((stat) => Card(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        title: Text(_formatDate(
                                            stat['date_stat'] ?? '')),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                                'Nouveaux: ${stat['nouveaux_cas'] ?? 0}'),
                                            Text(
                                                'Actifs: ${stat['cas_actifs'] ?? 0}'),
                                            Text(
                                                'Guéris: ${stat['cas_gueris'] ?? 0}'),
                                          ],
                                        ),
                                        trailing: const Icon(Icons.trending_up,
                                            color: Colors.blue),
                                      ),
                                    )),
                              ],
                            ),
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartTab(int index, String label, IconData icon) {
    final isSelected = _selectedChartIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedChartIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 18, color: isSelected ? Colors.white : Colors.grey),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    switch (_selectedChartIndex) {
      case 0:
        return _buildLineChart();
      case 1:
        return _buildBarChart();
      case 2:
        return _buildPieChart();
      case 3:
        return _buildAreaChart();
      default:
        return _buildLineChart();
    }
  }

  Widget _buildLineChart() {
    if (_stats.isEmpty) return const SizedBox.shrink();

    final reversedStats = _stats.reversed.toList();
    final spotsNouveaux = <FlSpot>[];
    final spotsActifs = <FlSpot>[];
    final spotsGueris = <FlSpot>[];

    for (int i = 0; i < reversedStats.length; i++) {
      final stat = reversedStats[i];
      spotsNouveaux
          .add(FlSpot(i.toDouble(), (stat['nouveaux_cas'] ?? 0).toDouble()));
      spotsActifs
          .add(FlSpot(i.toDouble(), (stat['cas_actifs'] ?? 0).toDouble()));
      spotsGueris
          .add(FlSpot(i.toDouble(), (stat['cas_gueris'] ?? 0).toDouble()));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Évolution des cas dans le temps',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData:
                      const FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles:
                          SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() < reversedStats.length &&
                              value.toInt() % 5 == 0) {
                            final stat = reversedStats[value.toInt()];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _formatDateShort(stat['date_stat'] ?? ''),
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spotsNouveaux,
                      isCurved: true,
                      color: Colors.red,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                    LineChartBarData(
                      spots: spotsActifs,
                      isCurved: true,
                      color: Colors.orange,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                    LineChartBarData(
                      spots: spotsGueris,
                      isCurved: true,
                      color: Colors.green,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem('Nouveaux', Colors.red),
                const SizedBox(width: 16),
                _buildLegendItem('Actifs', Colors.orange),
                const SizedBox(width: 16),
                _buildLegendItem('Guéris', Colors.green),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    if (_stats.isEmpty) return const SizedBox.shrink();

    final last7Days = _stats.take(7).toList().reversed.toList();
    final barGroups = <BarChartGroupData>[];

    for (int i = 0; i < last7Days.length; i++) {
      final stat = last7Days[i];
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: (stat['nouveaux_cas'] ?? 0).toDouble(),
              color: Colors.red,
              width: 8,
            ),
            BarChartRodData(
              toY: (stat['cas_actifs'] ?? 0).toDouble(),
              color: Colors.orange,
              width: 8,
            ),
            BarChartRodData(
              toY: (stat['cas_gueris'] ?? 0).toDouble(),
              color: Colors.green,
              width: 8,
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comparaison des cas (7 derniers jours)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  gridData:
                      const FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles:
                          SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() < last7Days.length) {
                            final stat = last7Days[value.toInt()];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _formatDateShort(stat['date_stat'] ?? ''),
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  barGroups: barGroups,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) => Colors.grey[800]!,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem('Nouveaux', Colors.red),
                const SizedBox(width: 16),
                _buildLegendItem('Actifs', Colors.orange),
                const SizedBox(width: 16),
                _buildLegendItem('Guéris', Colors.green),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart() {
    if (_stats.isEmpty) return const SizedBox.shrink();

    final totalPositifs = _stats[0]['total_cas_positifs'] ?? 0;
    final actifs = _stats[0]['cas_actifs'] ?? 0;
    final gueris = _stats[0]['cas_gueris'] ?? 0;
    final total = actifs + gueris;

    if (total == 0) return const SizedBox.shrink();

    final actifsPercent = (actifs / total * 100).toDouble();
    final guerisPercent = (gueris / total * 100).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Répartition des statuts',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(
                            value: actifsPercent,
                            color: Colors.orange,
                            title: '${actifsPercent.toStringAsFixed(1)}%',
                            radius: 80,
                          ),
                          PieChartSectionData(
                            value: guerisPercent,
                            color: Colors.green,
                            title: '${guerisPercent.toStringAsFixed(1)}%',
                            radius: 80,
                          ),
                        ],
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLegendItem('Actifs ($actifs)', Colors.orange),
                      const SizedBox(height: 8),
                      _buildLegendItem('Guéris ($gueris)', Colors.green),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAreaChart() {
    if (_stats.isEmpty) return const SizedBox.shrink();

    final reversedStats = _stats.reversed.toList();
    final spotsNouveaux = <FlSpot>[];
    final spotsActifs = <FlSpot>[];

    for (int i = 0; i < reversedStats.length; i++) {
      final stat = reversedStats[i];
      spotsNouveaux
          .add(FlSpot(i.toDouble(), (stat['nouveaux_cas'] ?? 0).toDouble()));
      spotsActifs
          .add(FlSpot(i.toDouble(), (stat['cas_actifs'] ?? 0).toDouble()));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tendances des cas',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  gridData:
                      const FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles:
                          SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() < reversedStats.length &&
                              value.toInt() % 5 == 0) {
                            final stat = reversedStats[value.toInt()];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _formatDateShort(stat['date_stat'] ?? ''),
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spotsNouveaux,
                      isCurved: true,
                      color: Colors.red,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.red.withOpacity(0.3),
                      ),
                    ),
                    LineChartBarData(
                      spots: spotsActifs,
                      isCurved: true,
                      color: Colors.orange,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.orange.withOpacity(0.3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem('Nouveaux', Colors.red),
                const SizedBox(width: 16),
                _buildLegendItem('Actifs', Colors.orange),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDateShort(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM').format(date);
    } catch (e) {
      return dateStr;
    }
  }
}
