# Authentication

Files: `lib/auth/**`, `lib/core/storage/local_storage.dart`, `lib/core/account/**`, `lib/admin/navigation/admin_nav_permissions.dart`, Dio interceptor in `lib/core/network/service_locator.dart`.

## Login
- Endpoint: `ApiEndpoints.login` = `/api/User/Login`, POST JSON from `LoginRequestModel(username, password, userRole)` through `AuthRepository.login`.
- Response: `LoginResponseModel{status, message, data, code}`; `LoginDataModel{userId, username, fullName, email, phoneNumber, investorCode, profileImage, userRole, token, isActive}`.
- `AuthRepository` converts `DioException` into `Exception(message)`.
- `LoginCubit.login(username, password, userRole, requiredRole, allowedRoles)`:
  1. clears `AuthNavigationGuard.suppressAuthenticatedNavigation` and `holdBlockedOverlay`;
  2. emits `LoginLoading`; calls repository;
  3. fails if `status == false` or no data;
  4. if a role was selected, its normalised value must equal the returned `userRole` (else "not registered as the selected role");
  5. if `allowedRoles` given (admin web), returned role must be in it; else if `requiredRole` given (mobile: `Investor`) it must match case-insensitively;
  6. `LocalStorage.saveSession(...)` (clears previous session first);
  7. for investors: `AccountBlockCubit.applyIsActive(data.isActive)` and `FreshLoginFlag.mark()` (the notification permission prompt and device-token registration now happen when the investor home mounts via `NotificationService.ensurePermissionAndRegister`; `LoginCubit` no longer depends on `NotificationService`);
  8. emits `LoginSuccess`.
- UI: mobile `LoginScreen` (investor), `AdminWebLoginScreen` (width >= 900, role dropdown Admin / Super Admin / Financial Manager / Marketing Manager mapped by `AdminNavPermissions.apiRoleForWebLoginLabel` to API values `Admin`, `SuperAdmin`, `FinancialManager`, `MarketingManager`).

## Token storage and use
- Bearer token stored under key `auth_token`: `flutter_secure_storage` on mobile/desktop, SharedPreferences on web (the `refresh_token` key is written by login from `LoginDataModel.refreshToken` and replaced on every token refresh). See LOCAL_STORAGE.md and SECURITY.md.
- Dio request interceptor reads `LocalStorage.getAuthToken()` on every request and sets `Authorization: Bearer <token>`, except for the login path where the header is removed.

## Session persistence
`LocalStorage.hasValidSession()` = non-empty token AND `is_logged_in == true`. `SplashScreen` uses it on every launch to skip login.

## Logout
`LoginCubit.logout({revokeServerSession = true})`: set `suppressAuthenticatedNavigation = true` before the first await, fire a best-effort `TokenRefreshService.revokeSession(accessToken)` (`POST /api/User/Logout`, not awaited; skipped for forced session expiry), `LocalStorage.clearSession()`, `AccountBlockCubit.reset()`, emit `LoginInitial`. Callers navigate to login themselves:
- Admin: `AdminMainScreen._onLogout` (confirm dialog -> logout -> `pushAndRemoveUntil` to `LoginScreen`).
- User: `UserProfileScreen` (calls `LoginCubit.logout()`; navigation handled there - see feature docs).
- Forced: `AccountBlockedOverlay` (see below).
The server logout call never blocks or fails the local logout.

## Roles and permissions (`AdminNavPermissions`)
Roles: `Admin`, `SuperAdmin`, `FinancialManager`, `MarketingManager`; investors use role string `Investor` (compared lowercase). `normalizeRole` lowercases and strips whitespace.
| Role | Allowed drawer items | Default item |
|---|---|---|
| MarketingManager | pendingRequests only | pendingRequests |
| FinancialManager | monthlyList only | monthlyList |
| SuperAdmin | all items; same review/modify actions as MarketingManager (Pending Requests) and FinancialManager (Monthly List) (PM 2026-12-03, P2) | dashboard |
| Admin | investors, fundingPayments, workProgress, manageUsers, duePayments, settings (no Dashboard, no Reports group, no Pending Requests, no Monthly List) (PM 2026-12-03, P1) | investors (first allowed) |
| other / null | all except pendingRequests and monthlyList (unchanged fallback) | dashboard |
Comment in source: "Local until backend permissions arrive" - permissions are client-side only; backend enforcement is not implemented yet; server-side role checks are planned by the backend team (security finding H2, decision D2 in DECISIONS.md). Logout is always available.

## Unauthorized (401/403) handling
On a 401 the Dio `onError` first asks `TokenRefreshService.recoverFromUnauthorized` to refresh the token and replay the request once. Only when the refresh token is rejected (401/403/400 from `/api/User/RefreshToken`) does `SessionExpiryHandler` log the user out and return to `LoginScreen`; a temporary refresh failure (offline, 5xx) keeps the session (see API_CLIENT_CORE.md, decision D6 superseded by D7). Per-repository 401/403 message mapping (e.g. `monthly_payment_list_repository.dart`, `due_payments_repository.dart`) still exists.

## Account block monitoring (investor, user build)
- `isActive == false` marks the investor blocked. Sources: login response, any Dio response for `ApiEndpoints.login` or `ApiEndpoints.investorDetails` (`AccountStatusMonitor.onResponse`, only when payload has `isActive`/`IsActive` and is an investor account), and polling.
- Polling: `UserMainScreen` timer every 5 s and on tab change calls `AccountStatusMonitor.refresh()` -> `ProfileRepository.getInvestorDetails(userId)` (skipped if not investor, no session, already blocked, or logout in progress).
- `AccountBlockCubit.applyIsActive` ignores updates once the session is cleared.
- `AccountBlockedOverlay` (`lib/core/account/account_blocked_overlay.dart`) covers the app; its logout sets `holdBlockedOverlay = true`, calls `LoginCubit.logout()`, navigates through `notificationNavigatorKey` to login, and clears the hold when the observer reports an auth route.
- Admin build does not use any of this.

## Mermaid
```mermaid
sequenceDiagram
  participant UI as LoginScreen
  participant LC as LoginCubit
  participant AR as AuthRepository
  participant API as Backend
  participant LS as LocalStorage
  participant ABC as AccountBlockCubit
  UI->>LC: login(username, password, role)
  LC->>AR: login
  AR->>API: POST /api/User/Login (no Authorization)
  API-->>AR: token, userRole, isActive
  LC->>LC: validate role vs selected / allowedRoles
  LC->>LS: saveSession (clear then write)
  LC->>ABC: applyIsActive (investor)
  LC-->>UI: LoginSuccess
  UI->>UI: pushReplacement(home shell)
  loop every 5s (user build)
    UI->>API: GET InvestorDetails/{id} (Bearer)
    API-->>ABC: isActive via AccountStatusMonitor
  end
  ABC-->>UI: AccountBlocked -> overlay -> logout -> LoginScreen
```
