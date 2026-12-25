import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/notification_models.dart';

const deviceNotificationChannels = [
  AndroidNotificationChannel(
    'marrynest_messages',
    'Messages',
    description: 'New messages about your celebration',
    importance: Importance.high,
  ),
  AndroidNotificationChannel(
    'marrynest_bookings',
    'Bookings and orders',
    description: 'Booking, order and payment updates',
    importance: Importance.high,
  ),
  AndroidNotificationChannel(
    'marrynest_updates',
    'MarryNest updates',
    description: 'Other account activity',
    importance: Importance.high,
  ),
];

NotificationDetails phoneNotificationDetails({
  String category = 'general',
  String? body,
}) {
  final channel =
      deviceNotificationChannels[category == 'chat'
          ? 0
          : category == 'booking'
          ? 1
          : 2];
  return NotificationDetails(
    android: AndroidNotificationDetails(
      channel.id,
      channel.name,
      channelDescription: channel.description,
      icon: 'ic_notification',
      color: const Color(0xff8c414e),
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.private,
      playSound: true,
      enableVibration: true,
      onlyAlertOnce: true,
      autoCancel: true,
      category: category == 'chat'
          ? AndroidNotificationCategory.message
          : category == 'booking'
          ? AndroidNotificationCategory.event
          : AndroidNotificationCategory.status,
      styleInformation: body == null ? null : BigTextStyleInformation(body),
    ),
    iOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );
}

int notificationLocalId(String id) =>
    id.codeUnits.fold(0, (hash, c) => ((hash * 31) + c) & 0x7fffffff);

class DeviceNotifications {
  final plugin = FlutterLocalNotificationsPlugin();

  Future<void> initialize({void Function(String?)? onTap}) async {
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          onTap?.call(response.payload),
    );
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    for (final channel in deviceNotificationChannels) {
      await android?.createNotificationChannel(channel);
    }
  }

  Future<bool> allowed({bool request = false}) async {
    if (Platform.isAndroid) {
      final android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (request) {
        return await android?.requestNotificationsPermission() ?? false;
      }
      return await android?.areNotificationsEnabled() ?? false;
    }
    if (Platform.isIOS) {
      final ios = plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (request) {
        return await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      final permissions = await ios?.checkPermissions();
      return permissions?.isEnabled ?? false;
    }
    return false;
  }

  Future<String?> launchPayload() async {
    final launch = await plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp == true
        ? launch?.notificationResponse?.payload
        : null;
  }

  Future<void> show(AppNotification notification, String payload) =>
      plugin.show(
        id: notificationLocalId(notification.id),
        title: notification.title.trim().isEmpty
            ? 'MarryNest'
            : notification.title,
        body: notification.message,
        notificationDetails: phoneNotificationDetails(
          category: notification.category,
          body: notification.message,
        ),
        payload: payload,
      );

  Future<void> showTest(String payload) => plugin.show(
    id: -1,
    title: 'MarryNest notifications are ready',
    body: 'This is a test notification from MarryNest.',
    notificationDetails: phoneNotificationDetails(
      body: 'This is a test notification from MarryNest.',
    ),
    payload: payload,
  );

  Future<void> openSettings() async {
    if (Platform.isAndroid) {
      await const MethodChannel('marrynest/notifications')
          .invokeMethod<void>('openSettings');
    }
  }

  Future<void> cancelAll() => plugin.cancelAll();
  Future<void> cancelTest() => plugin.cancel(id: -1);
  Future<void> cancel(String notificationId) =>
      plugin.cancel(id: notificationLocalId(notificationId));
}
