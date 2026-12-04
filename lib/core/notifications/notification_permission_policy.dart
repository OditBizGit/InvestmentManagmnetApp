import 'package:firebase_messaging/firebase_messaging.dart';

/// What [NotificationService.ensurePermissionAndRegister] should do for the
/// current permission status.
enum NotificationPermissionPlan {
  /// Do nothing.
  skip,

  /// Already allowed: just register the device token.
  registerOnly,

  /// Never answered: show the OS prompt, register if granted.
  requestOs,

  /// Denied earlier (Android): try the OS prompt again; if still denied, show
  /// our Settings dialog.
  requestOsThenSettings,

  /// Denied earlier (iOS never re-prompts): show our Settings dialog.
  settingsDialog,
}

/// Result reported to the UI after the permission flow ran.
enum NotificationPermissionOutcome { skipped, registered, needsSettings }

/// Pure decision table for the notification permission flow.
NotificationPermissionPlan planNotificationPermission({
  required AuthorizationStatus status,
  required bool afterFreshLogin,
  required bool isAndroid,
}) {
  switch (status) {
    case AuthorizationStatus.authorized:
    case AuthorizationStatus.provisional:
      return NotificationPermissionPlan.registerOnly;
    case AuthorizationStatus.notDetermined:
      return NotificationPermissionPlan.requestOs;
    case AuthorizationStatus.denied:
      if (!afterFreshLogin) return NotificationPermissionPlan.skip;
      return isAndroid
          ? NotificationPermissionPlan.requestOsThenSettings
          : NotificationPermissionPlan.settingsDialog;
    case AuthorizationStatus.deniedPermanently:
      // The OS will not show its prompt again on any platform.
      return afterFreshLogin
          ? NotificationPermissionPlan.settingsDialog
          : NotificationPermissionPlan.skip;
  }
}

/// In-memory one-shot flag: raised by `LoginCubit` on a successful investor
/// login, consumed once by the home screen. Deliberately not persisted so a
/// later app reopen is not mistaken for a fresh login.
class FreshLoginFlag {
  FreshLoginFlag._();

  static bool _pending = false;

  static void mark() => _pending = true;

  /// Returns the current value and resets it to false.
  static bool consume() {
    final value = _pending;
    _pending = false;
    return value;
  }
}
