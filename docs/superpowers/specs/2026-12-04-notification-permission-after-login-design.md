# Ask notification permission after login — design

## Intent
The OS notification prompt currently appears at app launch, over a blank screen, before the user knows anything about the app. It should appear only once an investor is logged in and has landed on the home screen. A user who said no gets another chance at their next login, again only on the home screen.

## Goals
- No notification prompt at launch, splash or login screen.
- Prompt shown once the investor home shell (`UserMainScreen`) mounts.
- Never-answered users: asked on any home mount (fresh login or reopen with saved session).
- Denied users: asked again on the home screen right after the next fresh login (not on every reopen).
- Where the OS will no longer show its dialog (iOS after denial, Android after the system blocks it), show our own dialog that explains notifications are off and offers an "Open Settings" button.
- Device token registered with the backend once permission is granted.

## Non-goals / anti-goals
- No custom pre-permission explainer before the first OS prompt.
- No nagging: at most one prompt/dialog per fresh login; never on plain reopen for denied users.
- Cold-start notification taps, foreground display and token refresh keep working exactly as today.
- Admin builds and web/desktop are untouched (NotificationService is mobile-only).

## Approaches considered
- **Timing A. Prompt during login** (awaited in `LoginCubit`): smallest edit, but login waits on a system dialog and the saved-session reopen case needs a second trigger.
- **Timing B. Prompt when investor home mounts (chosen):** one trigger point; login never blocks on the dialog.
- **Denied handling A. Re-call the OS request only:** no new code, but on iOS nothing ever appears again.
- **Denied handling B. OS request plus own Settings dialog (chosen):** the only way an iOS user gets a second chance; costs one small package.

## Design
1. `NotificationService.initialize()`: stop calling `_requestPermission()` and `registerDeviceToken()`. Local-notification init, Android channel, foreground options, `onMessage` / `onMessageOpenedApp` listeners, `getInitialMessage`, `onTokenRefresh` stay at startup.
2. New `NotificationService.ensurePermissionAndRegister({required bool afterFreshLogin})`, no-op unless `_isInvestorSession()`. Reads `getNotificationSettings()`, then:
   - **notDetermined:** `_requestPermission()` (FCM + Android 13+ permission), register token if granted.
   - **authorized / provisional:** register token silently.
   - **denied:** only if `afterFreshLogin`: on Android try the OS request first (it may show a dialog); if still denied (iOS, or Android blocked), return a "needs Settings" result so the UI can show our dialog. If not `afterFreshLogin`, do nothing.
   Order matters: on iOS the APNs token only arrives after permission, and `_waitForApnsToken` gives up after ~5s otherwise. Duplicate/concurrent calls must not overlap.
3. "Fresh login" signal: `LoginCubit` sets a one-shot flag on login success; `UserMainScreen` reads and clears it once on mount. In memory is enough: a flag that survives an app kill would turn a later reopen into a "fresh login" (my call, see below).
4. `UserMainScreen.initState`: if `getIt.isRegistered<NotificationService>()`, after the first frame call `ensurePermissionAndRegister(afterFreshLogin: <flag>)` un-awaited. If it reports "needs Settings", show the dialog from the screen's context: title/body saying notifications are off, buttons "Not now" and "Open Settings".
5. "Open Settings" opens the app's system settings page using the `app_settings` package (new dependency; lightest option, no native setup beyond the plugin). Chosen over `permission_handler`, which is heavier and needs iOS Podfile permission macros. Version resolved by the builder at plan time.
6. `LoginCubit.login`: remove its `registerDeviceToken()` call (now done from home). Remove the now-unused `notificationService` constructor parameter in `LoginCubit` / `service_locator.dart` if nothing else uses it; keep `handlePendingInitialMessage` wiring unchanged.
7. Docs: update `docs/DEVICE_INTEGRATIONS.md` (new flow, new method, dialog) and `docs/DEPENDENCIES.md` (new package).

## My calls (not discussed)
- Package is `app_settings`.
- The fresh-login flag is in memory, not persisted.
- "Not now" just dismisses; the next fresh login asks again.
- Dialog styling reuses the project's existing dialog/design-system widgets and colors (builder to find the closest existing one).
- Removing the `LoginCubit` notification dependency rather than leaving dead code.
- If the user later enables notifications in Settings, the next home mount sees "authorized" and registers the token silently.

## Left to the builder
Exact duplicate-call guard; how the "needs Settings" result is represented (enum vs bool); dialog copy wording within the intent above; whether a unit test is worthwhile (tests are minimal; Firebase is hard to mock, so manual verification on iOS and Android 13+ is acceptable: fresh install → allow; fresh install → deny → relogin → Settings dialog; reopen after deny → nothing).
