import 'package:maribel_wellness_centre_application/core/utils/app_log.dart';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:maribel_wellness_centre_application/core/account/auth_navigation_guard.dart';
import 'package:maribel_wellness_centre_application/core/notifications/notification_permission_policy.dart';
import 'package:maribel_wellness_centre_application/core/storage/local_storage.dart';
import 'package:maribel_wellness_centre_application/user/home/notification_screen.dart';
import 'package:maribel_wellness_centre_application/user/home/repository/notifications_repository.dart';

/// Top-level navigator key used for notification tap navigation.
final GlobalKey<NavigatorState> notificationNavigatorKey =
    GlobalKey<NavigatorState>();

class NotificationService {
  NotificationService({
    required NotificationsRepository notificationsRepository,
    required LocalStorage localStorage,
  }) : _notificationsRepository = notificationsRepository,
       _localStorage = localStorage;

  final NotificationsRepository _notificationsRepository;
  final LocalStorage _localStorage;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
        'maribel_high_importance',
        'Maribel Notifications',
        description: 'Push notifications for Maribel Maternity Care',
        importance: Importance.high,
      );

  bool _initialized = false;
  RemoteMessage? _pendingInitialMessage;

  Future<void> initialize() async {
    if (_initialized) return;

    // Permission is NOT requested here: it is asked on the investor home
    // screen after login via [ensurePermissionAndRegister].
    await _initLocalNotifications();

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Defer until after splash navigation so pushReplacement cannot drop the route.
    _pendingInitialMessage = await _messaging.getInitialMessage();

    _messaging.onTokenRefresh.listen((token) {
      _registerToken(token);
    });

    _initialized = true;
  }

  bool _permissionFlowRunning = false;

  /// Asks for notification permission when appropriate and registers the
  /// device token. Called when the investor home screen mounts.
  ///
  /// On iOS the permission must precede [registerDeviceToken]: the APNs token
  /// only arrives after permission is granted, and [_waitForApnsToken] gives
  /// up after ~5s otherwise.
  Future<NotificationPermissionOutcome> ensurePermissionAndRegister({
    required bool afterFreshLogin,
  }) async {
    if (!_isInvestorSession() || _permissionFlowRunning) {
      return NotificationPermissionOutcome.skipped;
    }
    _permissionFlowRunning = true;
    try {
      final plan = planNotificationPermission(
        status: await _currentAuthorizationStatus(),
        afterFreshLogin: afterFreshLogin,
        isAndroid: !kIsWeb && Platform.isAndroid,
      );

      switch (plan) {
        case NotificationPermissionPlan.skip:
          return NotificationPermissionOutcome.skipped;
        case NotificationPermissionPlan.registerOnly:
          await registerDeviceToken();
          return NotificationPermissionOutcome.registered;
        case NotificationPermissionPlan.settingsDialog:
          return NotificationPermissionOutcome.needsSettings;
        case NotificationPermissionPlan.requestOs:
        case NotificationPermissionPlan.requestOsThenSettings:
          await _requestPermission();
          if (_isGranted(await _currentAuthorizationStatus())) {
            await registerDeviceToken();
            return NotificationPermissionOutcome.registered;
          }
          // First-time decliners are not nagged again in the same session.
          return plan == NotificationPermissionPlan.requestOsThenSettings
              ? NotificationPermissionOutcome.needsSettings
              : NotificationPermissionOutcome.skipped;
      }
    } catch (e) {
      appLog('Notification permission flow failed: $e');
      return NotificationPermissionOutcome.skipped;
    } finally {
      _permissionFlowRunning = false;
    }
  }

  Future<AuthorizationStatus> _currentAuthorizationStatus() async =>
      (await _messaging.getNotificationSettings()).authorizationStatus;

  bool _isGranted(AuthorizationStatus status) =>
      status == AuthorizationStatus.authorized ||
      status == AuthorizationStatus.provisional;

  /// Opens the notification screen if the app was launched from a tap.
  /// Call after splash has navigated to the authenticated user home shell.
  void handlePendingInitialMessage() {
    // No-op on admin builds where [initialize] was never called.
    if (!_initialized || !_isInvestorSession()) {
      _pendingInitialMessage = null;
      return;
    }

    final message = _pendingInitialMessage;
    _pendingInitialMessage = null;
    if (message == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleNotificationTap(message);
    });
  }

  /// Fetches the current FCM token and registers it with the backend.
  Future<void> registerDeviceToken() async {
    if (!_isInvestorSession()) return;

    try {
      if (!kIsWeb && Platform.isIOS && !await _waitForApnsToken()) {
        appLog(
          'APNS token not received. Check the Push Notifications capability, '
          'the APNs key in Firebase, and that this is a real device.',
        );
        return;
      }
      final token = await _messaging.getToken();
      appLog("FCM token is $token");
      if (token == null || token.isEmpty) {
        appLog('FCM token unavailable');
        return;
      }
      await _registerToken(token);
    } catch (e) {
      appLog('Failed to register FCM device token: $e');
    }
  }

  /// On iOS the FCM token can only be fetched once APNs has handed the device
  /// token over, which happens asynchronously after permission is granted.
  Future<bool> _waitForApnsToken() async {
    for (var i = 0; i < 10; i++) {
      final apnsToken = await _messaging.getAPNSToken();
      if (apnsToken != null) return true;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return false;
  }

  bool _isInvestorSession() {
    if (!_localStorage.hasValidSession()) return false;
    final role = _localStorage.getUserRole()?.toLowerCase();
    return role == 'investor';
  }

  Future<void> _registerToken(String token) async {
    if (!_isInvestorSession()) return;
    if (kIsWeb) return;

    final platform = Platform.isIOS
        ? 'ios'
        : Platform.isAndroid
        ? 'android'
        : null;
    if (platform == null) return;

    try {
      await _notificationsRepository.registerDevice(
        deviceToken: token,
        platform: platform,
      );
      if (kDebugMode) {
        appLog('FCM device registered ($platform)');
      }
    } catch (e) {
      appLog('registerDevice failed: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (_) {
        _openNotificationScreen();
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_androidChannel);
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (kDebugMode) {
      appLog('Notification permission: ${settings.authorizationStatus}');
    }

    // FCM already requests POST_NOTIFICATIONS on Android 13+. Asking again via
    // flutter_local_notifications after a decline would show a second OS
    // prompt straight away (and a second decline is permanent), so only do it
    // when the first request was granted (then it is a no-op).
    if (!_isGranted(settings.authorizationStatus)) return;
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['message']?.toString();

    if (title == null && body == null) return;

    await _localNotifications.show(
      id: notification?.hashCode ?? message.hashCode,
      title: title ?? 'Maribel',
      body: body ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: message.data.toString(),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    if (kDebugMode) {
      appLog(
        'Notification tapped type=${message.data['type']} '
        'relatedId=${message.data['relatedId'] ?? message.data['referenceId']}',
      );
    }
    _openNotificationScreen();
  }

  void _openNotificationScreen() {
    if (AuthNavigationGuard.suppressAuthenticatedNavigation ||
        !_isInvestorSession()) {
      return;
    }

    final navigator = notificationNavigatorKey.currentState;
    if (navigator == null) return;

    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const NotificationScreen()),
    );
  }
}
