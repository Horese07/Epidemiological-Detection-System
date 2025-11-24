import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';

class AdminNotificationsScreen extends StatefulWidget {
  final String adminId;

  const AdminNotificationsScreen({super.key, required this.adminId});

  @override
  State<AdminNotificationsScreen> createState() => _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen>
    with SingleTickerProviderStateMixin {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.getApiBaseUrl(isIOS: false),
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  final _notifTitle = TextEditingController();
  final _notifMessage = TextEditingController();
  final _adviceTitle = TextEditingController();
  final _adviceMessage = TextEditingController();

  String _notifType = 'general';
  String _audience = 'ALL_USERS';
  String _adviceCategory = 'general';
  String _adviceFrequency = 'quotidien';

  bool _loading = true;
  List<dynamic> _notifications = [];
  List<dynamic> _conseils = [];

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _notifTitle.dispose();
    _notifMessage.dispose();
    _adviceTitle.dispose();
    _adviceMessage.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final notifResponse =
          await _dio.get('/api/admin/notifications', queryParameters: {'limit': 50});
      final conseilsResponse =
          await _dio.get('/api/admin/conseils', queryParameters: {'limit': 50});
      setState(() {
        _notifications = notifResponse.data['notifications'] as List<dynamic>? ?? [];
        _conseils = conseilsResponse.data['conseils'] as List<dynamic>? ?? [];
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement: $e')),
        );
      }
    }
  }

  Future<void> _submitNotification() async {
    if (_notifTitle.text.isEmpty || _notifMessage.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir le titre et le message.')),
      );
      return;
    }

    try {
      await _dio.post('/api/admin/notifications/public', data: {
        'admin_id': widget.adminId,
        'title': _notifTitle.text.trim(),
        'message': _notifMessage.text.trim(),
        'type_notification': _notifType,
        'audience': _audience,
      });

      _notifTitle.clear();
      _notifMessage.clear();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification publiée.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la publication: $e')),
        );
      }
    }
  }

  Future<void> _submitConseil() async {
    if (_adviceTitle.text.isEmpty || _adviceMessage.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir le titre et le contenu.')),
      );
      return;
    }

    try {
      await _dio.post('/api/admin/conseils/create', data: {
        'admin_id': widget.adminId,
        'title': _adviceTitle.text.trim(),
        'content': _adviceMessage.text.trim(),
        'categorie': _adviceCategory,
        'frequence': _adviceFrequency,
        'priorite': 7,
        'actif': true,
      });

      _adviceTitle.clear();
      _adviceMessage.clear();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conseil publié.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la création du conseil: $e')),
        );
      }
    }
  }

  Widget _buildNotificationForm() {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Créer une notification',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _notifTitle,
              decoration: const InputDecoration(
                labelText: 'Titre',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notifMessage,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _notifType,
                    decoration: const InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'general', child: Text('Général')),
                      DropdownMenuItem(value: 'conseil', child: Text('Conseil')),
                      DropdownMenuItem(value: 'alerte', child: Text('Alerte')),
                    ],
                    onChanged: (value) => setState(() => _notifType = value ?? 'general'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _audience,
                    decoration: const InputDecoration(
                      labelText: 'Audience',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'ALL_USERS',
                        child: Text('Tous les utilisateurs'),
                      ),
                    ],
                    onChanged: (value) => setState(() => _audience = value ?? 'ALL_USERS'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _submitNotification,
                icon: const Icon(Icons.send),
                label: const Text('Publier'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdviceForm() {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Créer un conseil',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _adviceTitle,
              decoration: const InputDecoration(
                labelText: 'Titre',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _adviceMessage,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Contenu',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _adviceCategory,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'general', child: Text('Général')),
                      DropdownMenuItem(value: 'prevention', child: Text('Prévention')),
                      DropdownMenuItem(value: 'symptomes', child: Text('Symptômes')),
                    ],
                    onChanged: (value) =>
                        setState(() => _adviceCategory = value ?? 'general'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _adviceFrequency,
                    decoration: const InputDecoration(
                      labelText: 'Fréquence',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'quotidien', child: Text('Quotidien')),
                      DropdownMenuItem(value: 'hebdomadaire', child: Text('Hebdomadaire')),
                      DropdownMenuItem(value: 'mensuel', child: Text('Mensuel')),
                    ],
                    onChanged: (value) =>
                        setState(() => _adviceFrequency = value ?? 'quotidien'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _submitConseil,
                icon: const Icon(Icons.lightbulb),
                label: const Text('Publier'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationList() {
    if (_notifications.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Aucune notification publique.'),
      );
    }

    return Column(
      children: _notifications.map((notif) {
        final data = notif as Map<String, dynamic>;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.campaign),
            title: Text(data['titre'] ?? ''),
            subtitle: Text(data['message'] ?? ''),
            trailing: Text(
              (data['date_envoi'] ?? '').toString().substring(0, 10),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAdviceList() {
    if (_conseils.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Aucun conseil publié.'),
      );
    }

    return Column(
      children: _conseils.map((conseil) {
        final data = conseil as Map<String, dynamic>;
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            leading: const Icon(Icons.tips_and_updates),
            title: Text(data['titre'] ?? ''),
            subtitle: Text(data['contenu'] ?? ''),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(data['categorie'] ?? ''),
                Text(
                  (data['created_at'] ?? '').toString().substring(0, 10),
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications & Conseils'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Notifications'),
            Tab(text: 'Conseils'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildNotificationForm(),
                      _buildNotificationList(),
                    ],
                  ),
                ),
                RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildAdviceForm(),
                      _buildAdviceList(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

