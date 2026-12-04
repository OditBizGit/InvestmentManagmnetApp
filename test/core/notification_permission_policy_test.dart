import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maribel_wellness_centre_application/core/notifications/notification_permission_policy.dart';

void main() {
  group('planNotificationPermission', () {
    test('authorized registers silently', () {
      expect(
        planNotificationPermission(
          status: AuthorizationStatus.authorized,
          afterFreshLogin: false,
          isAndroid: false,
        ),
        NotificationPermissionPlan.registerOnly,
      );
      expect(
        planNotificationPermission(
          status: AuthorizationStatus.provisional,
          afterFreshLogin: true,
          isAndroid: true,
        ),
        NotificationPermissionPlan.registerOnly,
      );
    });

    test('notDetermined requests the OS prompt on reopen and fresh login', () {
      for (final fresh in [true, false]) {
        for (final android in [true, false]) {
          expect(
            planNotificationPermission(
              status: AuthorizationStatus.notDetermined,
              afterFreshLogin: fresh,
              isAndroid: android,
            ),
            NotificationPermissionPlan.requestOs,
          );
        }
      }
    });

    test('denied on plain reopen does nothing', () {
      for (final android in [true, false]) {
        expect(
          planNotificationPermission(
            status: AuthorizationStatus.denied,
            afterFreshLogin: false,
            isAndroid: android,
          ),
          NotificationPermissionPlan.skip,
        );
      }
    });

    test('denied after fresh login on Android re-requests then falls back', () {
      expect(
        planNotificationPermission(
          status: AuthorizationStatus.denied,
          afterFreshLogin: true,
          isAndroid: true,
        ),
        NotificationPermissionPlan.requestOsThenSettings,
      );
    });

    test('denied after fresh login on iOS goes to the Settings dialog', () {
      expect(
        planNotificationPermission(
          status: AuthorizationStatus.denied,
          afterFreshLogin: true,
          isAndroid: false,
        ),
        NotificationPermissionPlan.settingsDialog,
      );
    });
  });

  group('deniedPermanently (OS will not prompt again)', () {
    test('goes to the Settings dialog after fresh login, even on Android', () {
      for (final android in [true, false]) {
        expect(
          planNotificationPermission(
            status: AuthorizationStatus.deniedPermanently,
            afterFreshLogin: true,
            isAndroid: android,
          ),
          NotificationPermissionPlan.settingsDialog,
        );
      }
    });

    test('does nothing on plain reopen', () {
      expect(
        planNotificationPermission(
          status: AuthorizationStatus.deniedPermanently,
          afterFreshLogin: false,
          isAndroid: true,
        ),
        NotificationPermissionPlan.skip,
      );
    });
  });

  group('FreshLoginFlag', () {
    test('consume returns true once after mark', () {
      expect(FreshLoginFlag.consume(), isFalse);
      FreshLoginFlag.mark();
      expect(FreshLoginFlag.consume(), isTrue);
      expect(FreshLoginFlag.consume(), isFalse);
    });
  });
}
