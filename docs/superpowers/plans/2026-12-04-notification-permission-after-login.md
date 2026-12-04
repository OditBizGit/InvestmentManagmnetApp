# Notification Permission After Login Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stop asking for notification permission at app launch; ask on the investor home screen instead, re-asking after a denial at the next fresh login with an "Open Settings" dialog where the OS can no longer prompt.

**Architecture:** A pure policy function decides what to do from the current permission status, whether this home mount follows a fresh login, and the platform. `NotificationService.ensurePermissionAndRegister` executes that plan and reports an outcome. `UserMainScreen` calls it on mount and shows our dialog when the outcome is `needsSettings`. `LoginCubit` raises an in-memory one-shot "fresh login" flag.

**Tech Stack:** Flutter, `firebase_messaging` ^16.7.0, `flutter_local_notifications`, new `app_settings` ^9.1.0, `get_it`, `sizer`.

**Spec:** `docs/superpowers/specs/2026-12-04-notification-permission-after-login-design.md`

## Global Constraints

- Notifications are investor-only and mobile-only (Android/iOS); admin builds, web and desktop must behave exactly as today.
- No OS permission prompt at launch, splash or login screen. `initialize()` must keep local-notification init, Android channel, foreground options, `onMessage` / `onMessageOpenedApp` listeners, `getInitialMessage` and `onTokenRefresh`.
- Fresh-login flag is in memory only (never persisted).
- "Not now" only dismisses; denied users are asked again at the next fresh login, never on plain reopen.
- One new package only: `app_settings` ^9.1.0 (verified latest on pub.dev). No other new packages.
- Reuse existing design-system widgets/colors (`AppColors`, `sizer`); model the dialog on `lib/core/utils/user_logout_confirm_dialog.dart`.
- Update `docs/DEVICE_INTEGRATIONS.md` and `docs/DEPENDENCIES.md`.
- Commit steps are checkpoints: run them only when the user asks to commit (project rule). Work is on branch `notification_permission_after_login`.
- Verify with `flutter analyze` and `flutter test` (both must be clean/green) after each task.

## Review Focus

1. Android 13+ with permission never asked: `getNotificationSettings()` may report `denied` rather than `notDetermined`; the user must still get the OS prompt on their first fresh login (policy: denied + fresh login + Android -> request OS). Manual check in Task 4.
2. Android denied user at next login: the OS dialog may show and be declined, then our Settings dialog follows immediately (double dialog). Accepted per spec; confirm it reads acceptably.
3. Investor A logs out, investor B logs in on the same device: flag is raised again and the device token is re-registered for B (covered by the policy test for authorized + fresh login -> registerOnly).
4. Non-investor logins (admin build on a phone) must not raise the flag or trigger any prompt (manual check; service is a no-op unless `_isInvestorSession()`).
5. Home screen unmounts while the permission flow is awaiting: no dialog shown, no crash (`mounted` check); rapid re-mounts must not run two flows at once (guard in service).

---

### Task 1: Permission policy and fresh-login flag

**Files:**
- Create: `lib/core/notifications/notification_permission_policy.dart`
- Test: `test/core/notification_permission_policy_test.dart`

**Interfaces:**
- Produces (all in `notification_permission_policy.dart`):
  - `enum NotificationPermissionPlan { skip, registerOnly, requestOs, requestOsThenSettings, settingsDialog }`
  - `enum NotificationPermissionOutcome { skipped, registered, needsSettings }`
  - `NotificationPermissionPlan planNotificationPermission({required AuthorizationStatus status, required bool afterFreshLogin, required bool isAndroid})`
  - `class FreshLoginFlag { static void mark(); static bool consume(); }` (`consume` returns the current value and resets it to false)

- [ ] **Step 1: Write the failing tests** in `test/core/notification_permission_policy_test.dart` (import `package:firebase_messaging/firebase_messaging.dart` for `AuthorizationStatus`). Test names and assertions:
  - `authorized registers silently`: `planNotificationPermission(status: authorized, afterFreshLogin: false, isAndroid: false)` equals `registerOnly`; same for `provisional` with `afterFreshLogin: true`.
  - `notDetermined requests the OS prompt on reopen and on fresh login`: both `afterFreshLogin` values on both platforms equal `requestOs`.
  - `denied on plain reopen does nothing`: `denied`, `afterFreshLogin: false`, both platforms equal `skip`.
  - `denied after fresh login on Android re-requests then falls back`: `isAndroid: true` equals `requestOsThenSettings`.
  - `denied after fresh login on iOS goes straight to the Settings dialog`: `isAndroid: false` equals `settingsDialog`.
  - `FreshLoginFlag.consume returns true once after mark`: `consume()` is false initially; after `mark()` it is true, then false on the next call.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/core/notification_permission_policy_test.dart`
Expected: FAIL (file/symbols not defined).

- [ ] **Step 3: Implement** the two enums, `planNotificationPermission` and `FreshLoginFlag` in `lib/core/notifications/notification_permission_policy.dart`, following the table the tests pin (authorized/provisional -> `registerOnly`; notDetermined -> `requestOs`; denied -> `skip` / `requestOsThenSettings` / `settingsDialog` per the tests). `FreshLoginFlag` is a private-constructor class with a static bool.

- [ ] **Step 4: Run to verify pass**

Run: `flutter test test/core/notification_permission_policy_test.dart`
Expected: PASS (6 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/core/notifications/notification_permission_policy.dart test/core/notification_permission_policy_test.dart
git commit -m "feat: add notification permission policy and fresh-login flag"
```

---

### Task 2: NotificationService defers permission to a new method

**Files:**
- Modify: `lib/core/notifications/notification_service.dart` (`initialize()` lines 41-68; `_requestPermission()` stays)

**Interfaces:**
- Consumes: `planNotificationPermission`, `NotificationPermissionPlan`, `NotificationPermissionOutcome` from Task 1.
- Produces: `Future<NotificationPermissionOutcome> NotificationService.ensurePermissionAndRegister({required bool afterFreshLogin})`.

- [ ] **Step 1: Slim down `initialize()`**: remove the `await _requestPermission();` call and the `if (_isInvestorSession()) { await registerDeviceToken(); }` block. Everything else in `initialize()` stays unchanged.

- [ ] **Step 2: Add `ensurePermissionAndRegister`** to `NotificationService`:
  - Returns `skipped` immediately if `!_isInvestorSession()` or a private `bool _permissionFlowRunning` is true; otherwise sets the flag and clears it in a `finally`.
  - Reads `(await _messaging.getNotificationSettings()).authorizationStatus`, computes the plan with `isAndroid: !kIsWeb && Platform.isAndroid`, then:
    - `skip` -> `skipped`.
    - `registerOnly` -> `await registerDeviceToken()`, return `registered`.
    - `requestOs` -> `await _requestPermission()`, re-read status; if `authorized` or `provisional` then `await registerDeviceToken()` and return `registered`, else return `skipped` (user just declined; no second dialog this time).
    - `requestOsThenSettings` -> `await _requestPermission()`, re-read status; granted -> register and `registered`, else `needsSettings`.
    - `settingsDialog` -> `needsSettings`.
  - Add a doc comment stating that on iOS the permission must precede `registerDeviceToken` because the APNs token only arrives after permission.

- [ ] **Step 3: Verify**

Run: `flutter analyze lib/core/notifications`
Expected: No issues found. (Existing callers of `registerDeviceToken` in `login_cubit.dart` still compile; they are removed in Task 4.)

- [ ] **Step 4: Commit**

```bash
git add lib/core/notifications/notification_service.dart
git commit -m "feat: move notification permission request out of initialize"
```

---

### Task 3: "Notifications are off" dialog and `app_settings`

**Files:**
- Modify: `pubspec.yaml` (dependencies)
- Create: `lib/core/utils/notifications_off_dialog.dart`

**Interfaces:**
- Produces: `Future<void> showNotificationsOffDialog(BuildContext context)`. Shows the dialog; if the user taps "Open Settings" it calls `AppSettings.openAppSettings(type: AppSettingsType.notification)`; "Not now" and barrier dismiss just close it.

- [ ] **Step 1: Add the dependency**

Run: `flutter pub add app_settings`
Expected: `pubspec.yaml` gains `app_settings: ^9.1.0` and `pubspec.lock` updates. If the resolved constraint differs, keep what pub resolves.

- [ ] **Step 2: Implement `showNotificationsOffDialog`** in `lib/core/utils/notifications_off_dialog.dart`, copying the layout of `showUserLogoutConfirmDialog` (same `Dialog` shape, paddings, `AppColors`, `sizer` text sizes, outlined + elevated button row). Copy: title `Notifications are off`; body `Turn on notifications in Settings to get updates about your investment.`; buttons `Not now` (outlined) and `Open Settings` (accent). Use the dialog's own `dialogContext` to pop a `bool`, then call `AppSettings.openAppSettings(type: AppSettingsType.notification)` only when it returns true.

- [ ] **Step 3: Verify**

Run: `flutter pub get && flutter analyze`
Expected: No issues found.

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/core/utils/notifications_off_dialog.dart
git commit -m "feat: add notifications-off dialog with Open Settings"
```

---

### Task 4: Wire home screen, login, DI and docs

**Files:**
- Modify: `lib/user/navigation/user_main_screen.dart` (`initState`, lines ~47-57)
- Modify: `lib/auth/cubit/login_cubit.dart` (constructor lines 18-25, call at line 123-125, imports)
- Modify: `lib/core/network/service_locator.dart` (the `LoginCubit` factory at ~lines 264-269)
- Modify: `docs/DEVICE_INTEGRATIONS.md`, `docs/DEPENDENCIES.md`

**Interfaces:**
- Consumes: `FreshLoginFlag`, `NotificationPermissionOutcome` (Task 1); `NotificationService.ensurePermissionAndRegister` (Task 2); `showNotificationsOffDialog` (Task 3).

- [ ] **Step 1: `LoginCubit`**: delete the `NotificationService? _notificationService` field, its constructor parameter and the `notification_service.dart` import; replace the `registerDeviceToken()` block (investor branch at ~line 123) with `FreshLoginFlag.mark();` placed before `emit(LoginSuccess(response))`, still only for `userRole == 'investor'`. Import `notification_permission_policy.dart`.

- [ ] **Step 2: `service_locator.dart`**: remove the `notificationService:` argument from the `LoginCubit` factory. Leave the commented-out legacy blocks alone. `NotificationService` registration stays (used by splash, login screen and the home screen).

- [ ] **Step 3: `UserMainScreen`**: at the end of `initState`, schedule `WidgetsBinding.instance.addPostFrameCallback((_) => _promptForNotifications())`. Add `Future<void> _promptForNotifications() async` that: returns if `!getIt.isRegistered<NotificationService>()`; reads `final fresh = FreshLoginFlag.consume();` (consume exactly once per mount, before any await); awaits `getIt<NotificationService>().ensurePermissionAndRegister(afterFreshLogin: fresh)`; then, only if `mounted` and the outcome is `needsSettings`, awaits `showNotificationsOffDialog(context)`. Add the needed imports.

- [ ] **Step 4: Docs**: in `docs/DEVICE_INTEGRATIONS.md` rewrite the `NotificationService` bullets so `initialize()` no longer requests permission or registers the token, and add `ensurePermissionAndRegister` (plan table, outcomes, fresh-login flag, home-mount trigger, Settings dialog, `LoginCubit` no longer registers the token). Add `| app_settings | ^9.1.0 | Open app notification settings from the permission dialog |` to `docs/DEPENDENCIES.md` next to the other plugin rows.

- [ ] **Step 5: Verify automated checks**

Run: `flutter analyze && flutter test`
Expected: No analyzer issues; all tests pass (including the 6 new ones).

- [ ] **Step 6: Manual verification on devices** (Firebase is not practical to mock; record results in the PR description):
  - iOS, fresh install: launch shows splash then login with no prompt; log in -> OS prompt appears on home -> Allow -> token registered (check `FCM device registered` log in debug).
  - iOS, fresh install, tap Don't Allow; reopen app -> nothing; log out and log in -> "Notifications are off" dialog -> Open Settings lands on the app's settings page; "Not now" just closes.
  - Android 13+, fresh install: prompt on home after first login (Review Focus 1). Deny once, log out/in -> OS prompt again, then our dialog if declined again (Review Focus 2).
  - Log in as investor A, log out, log in as investor B -> no prompt if already granted and B's token registers.
  - Cold start from a notification tap still opens the notification screen.

- [ ] **Step 7: Commit**

```bash
git add lib/user/navigation/user_main_screen.dart lib/auth/cubit/login_cubit.dart lib/core/network/service_locator.dart docs/DEVICE_INTEGRATIONS.md docs/DEPENDENCIES.md
git commit -m "feat: request notification permission from home after login"
```
