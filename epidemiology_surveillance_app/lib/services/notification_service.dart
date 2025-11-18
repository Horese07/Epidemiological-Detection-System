import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart';
import '../models/alert.dart';

class NotificationService {
  static const String _channelKey = 'epidemiology_alerts';
  static const String _channelName = 'Alertes Épidémiologiques';
  static const String _channelDescription = 'Canal pour les alertes de contact et notifications de santé';

  // Initialiser le service de notifications
  static Future<void> initialize() async {
    await AwesomeNotifications().initialize(
      null,
      [
        NotificationChannel(
          channelKey: _channelKey,
          channelName: _channelName,
          channelDescription: _channelDescription,
          defaultColor: const Color(0xFF9D50DD),
          ledColor: Colors.white,
          importance: NotificationImportance.High,
          channelShowBadge: true,
          playSound: true,
          enableVibration: true,
        ),
      ],
    );

    // Demander les permissions
    await requestPermission();
  }

  // Demander les permissions de notification
  static Future<bool> requestPermission() async {
    return await AwesomeNotifications().isNotificationAllowed();
  }

  // Afficher une notification d'alerte
  static Future<void> showAlertNotification(Alert alert) async {
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: alert.id.hashCode,
        channelKey: _channelKey,
        title: alert.title,
        body: alert.message,
        notificationLayout: NotificationLayout.BigText,
        category: NotificationCategory.Message,
        payload: {
          'alert_id': alert.id,
          'alert_type': alert.type,
        },
      ),
      actionButtons: [
        NotificationActionButton(
          key: 'VIEW_DETAILS',
          label: 'Voir détails',
          actionType: ActionType.Default,
        ),
        NotificationActionButton(
          key: 'FALSE_POSITIVE',
          label: 'Faux positif',
          actionType: ActionType.Default,
        ),
      ],
    );
  }

  // Afficher une notification de qualité de l'air
  static Future<void> showAirQualityNotification(String zoneName, String qualityStatus) async {
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: 'air_quality_${DateTime.now().millisecondsSinceEpoch}'.hashCode,
        channelKey: _channelKey,
        title: 'Qualité de l\'air - $zoneName',
        body: 'La qualité de l\'air est actuellement: $qualityStatus',
        notificationLayout: NotificationLayout.Default,
        category: NotificationCategory.Status,
      ),
    );
  }

  // Afficher le conseil du jour
  static Future<void> showDailyTip(String title, String body, String icon) async {
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: 'daily_tip_${DateTime.now().day}'.hashCode,
        channelKey: _channelKey,
        title: title,
        body: body,
        notificationLayout: NotificationLayout.BigText,
        category: NotificationCategory.Reminder,
        bigPicture: icon,
      ),
      schedule: NotificationCalendar(
        hour: 9,
        minute: 0,
        second: 0,
        millisecond: 0,
        repeats: false,
      ),
    );
  }

  // Afficher une notification de niveau de foule
  static Future<void> showCrowdLevelNotification(String zoneName, String level) async {
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: 'crowd_${DateTime.now().millisecondsSinceEpoch}'.hashCode,
        channelKey: _channelKey,
        title: 'Niveau de foule - $zoneName',
        body: 'Le niveau de foule est actuellement: $level',
        notificationLayout: NotificationLayout.Default,
        category: NotificationCategory.Status,
      ),
    );
  }

  // Planifier les notifications quotidiennes
  static Future<void> scheduleDailyNotifications() async {
    // Conseil du jour à 9h
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: 1000,
        channelKey: _channelKey,
        title: 'Conseil du jour',
        body: 'Nouveau conseil de prévention disponible',
        notificationLayout: NotificationLayout.Default,
        category: NotificationCategory.Reminder,
      ),
      schedule: NotificationCalendar(
        hour: 9,
        minute: 0,
        second: 0,
        repeats: true,
      ),
    );
  }

  // Annuler une notification spécifique
  static Future<void> cancelNotification(int id) async {
    await AwesomeNotifications().cancel(id);
  }

  // Annuler toutes les notifications
  static Future<void> cancelAllNotifications() async {
    await AwesomeNotifications().cancelAll();
  }

  // Vérifier si les notifications sont activées
  static Future<bool> areNotificationsEnabled() async {
    return await AwesomeNotifications().isNotificationAllowed();
  }

  // Ouvrir les paramètres de notification
  static Future<void> openNotificationSettings() async {
    await AwesomeNotifications().showNotificationConfigPage();
  }

  // Gérer les actions de notification
  static void setNotificationActionHandler(Function(ReceivedAction) handler) {
    AwesomeNotifications().setListeners(
      onActionReceivedMethod: (ReceivedAction receivedAction) async {
        handler(receivedAction);
      },
    );
  }
}