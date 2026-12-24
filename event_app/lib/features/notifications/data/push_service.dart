import '../../../core/config/push_config.dart';
import '../domain/push_registration_service.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/utils/transaction_id.dart';
import '../../payments/payments.dart';
import '../domain/notification_models.dart';
import 'notification_repository.dart';

const _storage = FlutterSecureStorage();
const _bindingKey = 'mn_push_binding';

FirebaseOptions? firebaseOptions() {
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY'),
      appId = String.fromEnvironment('FIREBASE_APP_ID'),
      projectId = String.fromEnvironment('FIREBASE_PROJECT_ID'),
      sender = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  if ([apiKey, appId, projectId, sender].any((v) => v.isEmpty)) return null;
  return const FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: sender,
    projectId: projectId,
    iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
  );
}

Future<bool>? _pushInitialization;

Future<bool> initializePush() => _pushInitialization ??= _initializePush()
    .whenComplete(() => _pushInitialization = null);

Future<bool> _initializePush() async {
  if (!pushConfigured || (!Platform.isAndroid && !Platform.isIOS)) return false;
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: firebaseOptions());
    }
    FirebaseMessaging.onBackgroundMessage(marryNestBackgroundMessage);
    return true;
  } catch (_) {
    return false;
  }
}

int notificationLocalId(String id) =>
    id.codeUnits.fold(0, (hash, c) => ((hash * 31) + c) & 0x7fffffff);
Future<FlutterLocalNotificationsPlugin> localNotifications({
  void Function(String?)? onTap,
}) async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
    onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
  );
  await plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(
        const AndroidNotificationChannel(
          'marrynest_updates',
          'MarryNest updates',
          description: 'Private account activity',
          importance: Importance.high,
        ),
      );
  return plugin;
}

Future<void> presentPush(
  RemoteMessage message,
  FlutterLocalNotificationsPlugin plugin,
) async {
  final hint = PushHint.parse(message.data);
  if (hint == null) return;
  final raw = await _storage.read(key: _bindingKey);
  if (raw == null) return;
  final binding = jsonObject(jsonDecode(raw));
  if (binding['registration'] != hint.registrationId) return;
  final seenKey = 'mn_push_seen_${hint.registrationId}';
  final seen = (jsonDecode(await _storage.read(key: seenKey) ?? '[]') as List)
      .cast<String>();
  if (seen.contains(hint.notificationId)) return;
  seen.add(hint.notificationId);
  await _storage.write(
    key: seenKey,
    value: jsonEncode(
      seen.length > 200 ? seen.sublist(seen.length - 200) : seen,
    ),
  );
  // Recheck after async storage operations in case logout raced delivery.
  if (await _storage.read(key: _bindingKey) != raw) return;
  await plugin.show(
    id: notificationLocalId(hint.notificationId),
    title: 'MarryNest',
    body: 'You have an account update. Open MarryNest to view it.',
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'marrynest_updates',
        'MarryNest updates',
        importance: Importance.high,
        priority: Priority.high,
        visibility: NotificationVisibility.private,
      ),
      iOS: DarwinNotificationDetails(),
    ),
    payload: jsonEncode(message.data),
  );
}

@pragma('vm:entry-point')
Future<void> marryNestBackgroundMessage(RemoteMessage message) async {
  if (!await initializePush()) return;
  try {
    await presentPush(message, await localNotifications());
  } catch (_) {
    /* Inbox remains authoritative when OS background execution is denied. */
  }
}

class PushService implements PushRegistrationService {
  PushService(
    this.repository,
    this.onTap,
    this.onUpdate, {
    this.suppressForeground,
  });
  final NotificationRepository repository;
  final Future<void> Function(String) onTap;
  final void Function() onUpdate;
  final Future<bool> Function(String notificationId)? suppressForeground;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  FlutterLocalNotificationsPlugin? _local;
  String? _owner, _registration;
  int _epoch = 0;
  Future<void>? _registering;
  @override
  Future<bool> start(String owner, {bool requestPermission = false}) async {
    final e = ++_epoch;
    _owner = owner;
    if (!await initializePush() || e != _epoch) return false;
    final messaging = FirebaseMessaging.instance;
    final settings = requestPermission
        ? await messaging.requestPermission()
        : await messaging.getNotificationSettings();
    if (e != _epoch) return false;
    if (![
      AuthorizationStatus.authorized,
      AuthorizationStatus.provisional,
    ].contains(settings.authorizationStatus)) {
      await disable();
      return false;
    }
    _local = await localNotifications(
      onTap: (payload) {
        handleTap(payload);
      },
    );
    if (e != _epoch) return false;
    final raw = await _storage.read(key: _bindingKey);
    final binding = raw == null ? null : jsonObject(jsonDecode(raw));
    _registration = binding?['owner'] == owner
        ? binding!['registration'] as String?
        : null;
    _registration ??= transactionId();
    if (Platform.isIOS && await messaging.getAPNSToken() == null) return false;
    // The shared backend uses FCM registration tokens, not installation IDs.
    // ignore: deprecated_member_use
    final token = await messaging.getToken();
    if (e != _epoch || token == null) return false;
    _registering = _register(owner, token, e);
    await _registering;
    if (e != _epoch) return false;
    for (final s in _subscriptions) {
      await s.cancel();
    }
    _subscriptions.clear();
    _subscriptions.add(
      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((token) {
        _registering = _register(owner, token, e).catchError((_) {});
      }),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen((m) async {
        if (e != _epoch) return;
        onUpdate();
        try {
          final hint = PushHint.parse(m.data);
          if (hint != null &&
              await suppressForeground?.call(hint.notificationId) == true) {
            return;
          }
          if (e != _epoch) return;
          await presentPush(m, _local!);
        } catch (_) {}
      }),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen((m) {
        handleTap(jsonEncode(m.data));
      }),
    );
    final launch = await _local!.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      await handleTap(launch?.notificationResponse?.payload);
    }
    final initial = await messaging.getInitialMessage();
    if (initial != null) await handleTap(jsonEncode(initial.data));
    return e == _epoch;
  }

  Future<void> _register(String owner, String token, int e) async {
    if (e != _epoch) return;
    var registration = _registration!;
    try {
      await repository.register(
        registration,
        token,
        Platform.isIOS ? 'ios' : 'android',
      );
    } catch (_) {
      if (e != _epoch) return;
      registration = transactionId();
      await repository.register(
        registration,
        token,
        Platform.isIOS ? 'ios' : 'android',
      );
    }
    if (e != _epoch) {
      try {
        await repository.unregister(registration);
      } catch (_) {}
      return;
    }
    _registration = registration;
    await _storage.write(
      key: _bindingKey,
      value: jsonEncode({'owner': owner, 'registration': registration}),
    );
  }

  Future<void> handleTap(String? payload) async {
    if (payload == null || _owner == null) return;
    try {
      final hint = PushHint.parse(jsonObject(jsonDecode(payload)));
      if (hint != null && hint.registrationId == _registration) {
        await onTap(hint.notificationId);
      }
    } catch (_) {
      /* Untrusted payload cannot supply a route. */
    }
  }

  @override
  Future<void> disable() async {
    _epoch++;
    _owner = null;
    final registration = _registration;
    _registration = null;
    for (final s in _subscriptions) {
      await s.cancel();
    }
    _subscriptions.clear();
    await _registering;
    await _storage.delete(key: _bindingKey);
    await _local?.cancelAll();
    if (registration != null) {
      try {
        await repository.unregister(registration);
      } catch (_) {
        /* Session revocation independently prevents server delivery. */
      }
    }
    if (Firebase.apps.isNotEmpty) {
      try {
        // ignore: deprecated_member_use
        await FirebaseMessaging.instance.deleteToken();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _epoch++;
    _owner = null;
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
  }
}
