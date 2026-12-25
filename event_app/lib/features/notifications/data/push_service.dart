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
import 'device_notifications.dart';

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

Future<FlutterLocalNotificationsPlugin> localNotifications({
  void Function(String?)? onTap,
}) async {
  final device = DeviceNotifications();
  await device.initialize(onTap: onTap);
  return device.plugin;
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
    notificationDetails: phoneNotificationDetails(),
    payload: jsonEncode(message.data),
  );
  if (await _storage.read(key: _bindingKey) != raw) {
    await plugin.cancel(id: notificationLocalId(hint.notificationId));
  }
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
    this.onOpenInbox,
    DeviceNotifications? device,
  }) : device = device ?? DeviceNotifications();
  final NotificationRepository repository;
  final Future<void> Function(String) onTap;
  final void Function() onUpdate;
  final Future<bool> Function(String notificationId)? suppressForeground;
  final Future<void> Function()? onOpenInbox;
  final DeviceNotifications device;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  final _known = <String>{};
  String? _owner, _registration, _handledLaunch;
  int _epoch = 0;
  bool _remoteReady = false, _seeded = false;
  Future<void>? _registering;
  Future<bool>? _starting;
  Future<void> _alerts = Future.value();

  @override
  Future<bool> start(String owner, {bool requestPermission = false}) {
    if (_starting != null && _owner == owner && !requestPermission) {
      return _starting!;
    }
    final task = _start(owner, requestPermission: requestPermission);
    _starting = task;
    return task.whenComplete(() {
      if (identical(_starting, task)) _starting = null;
    });
  }

  Future<bool> _start(String owner, {required bool requestPermission}) async {
    if (_owner == owner && _registration != null && !requestPermission) {
      try {
        if (await device.allowed()) return true;
      } catch (_) {}
    }
    final e = ++_epoch;
    _owner = owner;
    _registration = null;
    _remoteReady = false;
    _known.clear();
    _seeded = false;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    try {
      await device.initialize(
        onTap: (payload) {
          unawaited(handleTap(payload));
        },
      );
      if (e != _epoch) return false;
      if (!await device.allowed(request: requestPermission)) {
        if (e == _epoch) {
          try {
            await disable();
          } catch (_) {}
        }
        return false;
      }
      if (e != _epoch) return false;
      final raw = await _storage.read(key: _bindingKey);
      final binding = raw == null ? null : jsonObject(jsonDecode(raw));
      if (binding != null && binding['owner'] != owner) {
        await device.cancelAll();
        _handledLaunch = null;
      }
      if (e != _epoch) return false;
      _registration = binding?['owner'] == owner
          ? binding!['registration'] as String?
          : null;
      _registration ??= transactionId();
      await _storeBinding(owner);
      if (e != _epoch) return false;
      try {
        final initial = await repository.inbox(1, 'all', false);
        if (e != _epoch) return false;
        _known.addAll(initial.rows.map((n) => n.id));
        _seeded = true;
      } catch (_) {
        /* A network outage must not block OS permission setup. */
      }
      final launch = await device.launchPayload();
      if (e != _epoch) return false;
      if (launch != null && launch != _handledLaunch) {
        _handledLaunch = launch;
        await handleTap(launch);
      }
      if (!pushConfigured || !await initializePush() || e != _epoch) {
        return e == _epoch;
      }
      final messaging = FirebaseMessaging.instance;
      if (Platform.isIOS && await messaging.getAPNSToken() == null) return true;
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (e != _epoch || token == null) return e == _epoch;
      _registering = _register(owner, token, e);
      await _registering;
      if (e != _epoch) return false;
      _remoteReady = true;
      _subscriptions.add(
        // ignore: deprecated_member_use
        messaging.onTokenRefresh.listen((token) {
          _registering = _register(owner, token, e).catchError((_) {});
        }),
      );
      _subscriptions.add(
        FirebaseMessaging.onMessage.listen((message) {
          if (e != _epoch) return;
          onUpdate();
          _alerts = _alerts
              .catchError((_) {})
              .then((_) async {
                if (e != _epoch) return;
                final hint = PushHint.parse(message.data);
                if (hint != null &&
                    await suppressForeground?.call(hint.notificationId) ==
                        true) {
                  if (e == _epoch) await _remember(hint.notificationId);
                  return;
                }
                if (e == _epoch) await presentPush(message, device.plugin);
              })
              .catchError((_) {});
        }),
      );
      _subscriptions.add(
        FirebaseMessaging.onMessageOpenedApp.listen((message) {
          unawaited(handleTap(jsonEncode(message.data)));
        }),
      );
      final initial = await messaging.getInitialMessage();
      if (initial != null && e == _epoch) {
        await handleTap(jsonEncode(initial.data));
      }
      return e == _epoch;
    } catch (_) {
      // Local notifications remain available when remote registration is unavailable.
      return e == _epoch && _registration != null;
    }
  }

  Future<void> _storeBinding(String owner) => _storage.write(
    key: _bindingKey,
    value: jsonEncode({'owner': owner, 'registration': _registration}),
  );

  @override
  Future<PhoneNotificationStatus> status() async {
    try {
      return PhoneNotificationStatus(
        enabled: await device.allowed(),
        backgroundReady: _remoteReady,
      );
    } catch (_) {
      return const PhoneNotificationStatus();
    }
  }

  @override
  Future<void> openSettings() => device.openSettings();

  @override
  Future<bool> testNotification() async {
    final e = _epoch, owner = _owner, registration = _registration;
    if (owner == null ||
        registration == null ||
        !await device.allowed() ||
        e != _epoch) {
      return false;
    }
    await device.showTest(
      jsonEncode({'test': true, 'registrationId': registration}),
    );
    if (e != _epoch) {
      await device.cancelTest();
      return false;
    }
    return true;
  }

  Future<List<String>> _seen(String registration) async => (jsonDecode(
    await _storage.read(key: 'mn_push_seen_$registration') ?? '[]',
  ) as List).cast<String>();

  Future<void> _remember(String id) async {
    final registration = _registration;
    if (registration == null) return;
    final seen = await _seen(registration);
    if (seen.contains(id)) return;
    seen.add(id);
    await _storage.write(
      key: 'mn_push_seen_$registration',
      value: jsonEncode(
        seen.length > 200 ? seen.sublist(seen.length - 200) : seen,
      ),
    );
  }

  @override
  Future<void> receive(String? notificationId) {
    final e = _epoch;
    return _alerts = _alerts
        .catchError((_) {})
        .then((_) async {
          await _starting;
          final owner = _owner, registration = _registration;
          if (e != _epoch ||
              owner == null ||
              registration == null ||
              !await device.allowed()) {
            return;
          }
          final page = await repository.inbox(1, 'all', false);
          if (e != _epoch) return;
          final candidates = page.rows
              .where(
                (n) =>
                    !n.read &&
                    (notificationId != null
                        ? n.id == notificationId
                        : _seeded && !_known.contains(n.id)),
              )
              .toList();
          _known.addAll(page.rows.map((n) => n.id));
          while (_known.length > 200) {
            _known.remove(_known.first);
          }
          _seeded = true;
          for (final notification in candidates.reversed) {
            if (e != _epoch ||
                (await _seen(registration)).contains(notification.id)) {
              continue;
            }
            if (await suppressForeground?.call(notification.id) == true) {
              if (e == _epoch) await _remember(notification.id);
              continue;
            }
            if (e != _epoch) return;
            await device.show(
              notification,
              jsonEncode({
                'notificationId': notification.id,
                'registrationId': registration,
              }),
            );
            if (e != _epoch) {
              await device.cancel(notification.id);
              return;
            }
            await _remember(notification.id);
          }
        })
        .catchError((_) {
          /* The inbox remains authoritative when OS presentation fails. */
        });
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
    await _storeBinding(owner);
  }

  Future<void> handleTap(String? payload) async {
    if (payload == null || _owner == null) return;
    try {
      final data = jsonObject(jsonDecode(payload));
      if (data['test'] == true && data['registrationId'] == _registration) {
        await onOpenInbox?.call();
        return;
      }
      final hint = PushHint.parse(data);
      if (hint != null && hint.registrationId == _registration) {
        await onTap(hint.notificationId);
      }
    } catch (_) {
      /* Payloads cannot supply routes or select another account. */
    }
  }

  @override
  Future<void> disable() async {
    _epoch++;
    _owner = null;
    _remoteReady = false;
    final registration = _registration;
    _registration = null;
    _known.clear();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    try {
      await _registering;
    } catch (_) {}
    await _storage.delete(key: _bindingKey);
    await device.cancelAll();
    if (registration != null) {
      try {
        await repository.unregister(registration);
      } catch (_) {}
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
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }
}
