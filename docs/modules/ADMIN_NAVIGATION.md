# Admin Navigation (Shell, Drawer, Role Permissions)

Source: `lib/admin/navigation/` (admin_nav_permissions.dart and admin_main_screen.dart have uncommitted edits).

## Purpose
Hosts the admin web shell: a side drawer plus an `IndexedStack` of module screens, with role-based visibility of drawer items.

## Files
| Path | Class | Role |
|---|---|---|
| admin_main_screen.dart | `AdminMainScreen` | Shell; holds selected item, collapse state, logout |
| admin_side_drawer.dart | `AdminSideDrawer`, `AdminDrawerItem` (enum), `AdminNavigateNotification`, `_DrawerDestination`, `_ExpandableDrawerGroup`, `_AppVersionLabel`, `_DrawerNavTile` | Drawer UI and destinations |
| admin_nav_permissions.dart | `AdminNavPermissions` | Role -> allowed items |

## Screens & widgets
- `AdminMainScreen`: `LayoutBuilder`; drawer collapses when width < 1050 and expands when > 1180 (hysteresis). Body = `Row[AdminSideDrawer, Expanded(Column[IndexedStack, AdminFooter])]`. `NotificationListener<AdminNavigateNotification>` calls `_onSelect`.
- `AdminDrawerItem` enum order (also the IndexedStack index): dashboard, investors, fundingPayments, workProgress, reports, staffReport, expectedVsActual, refundTermination, investorStatement, manageUsers, duePayments, pendingRequests, settings, monthlyList. `collectionAging` (after staffReport) is commented out for now with its drawer entry, `_screenFor` case and import, each marked `// PM 2026-11-23: Collection Aging hidden for now — uncomment to restore.` (R35).
- Environment label: in the expanded drawer a small muted text ("Maribel Live" or "Maribel Dummy") sits directly under the logo. It comes from `kEnvironmentLabel` (`service_locator.dart`), derived from `kBaseUrl`; no label when `kBaseUrl` matches neither known URL, and none in the collapsed drawer. `AdminSideDrawer` takes an optional `environmentLabel` (omitted = `kEnvironmentLabel`, explicit null = no label) for tests.
- Drawer labels: Dashboard, Investors, Payments, Work Progress, Reports (group: Overview, Staff Report, Expected vs Actual, Refunds & Terminations, Investor Statement), Pending Requests, Monthly List, User Management (group: Manage Users, Due Payments), Settings; plus Logout (always shown, outside permission set). Groups are hidden when no child is allowed.
- `_screenFor(item)` returns `SizedBox.shrink()` if the role cannot open it (so its init fetch never runs); otherwise builds the screen with `isActive: _selectedItem == item`. Settings and Work Progress take no `isActive`.
- Mapping: dashboard->`AdminHomeScreen`, investors->`AdminInvestorsScreen`, fundingPayments->`AdminFundingPaymentsScreen`, workProgress->`AdminWorkProgressScreen`, reports->`AdminReportsScreen`, staffReport->`StaffReportScreen`, (collectionAging->`CollectionAgingScreen`, commented out), expectedVsActual->`ExpectedVsActualScreen`, refundTermination->`RefundTerminationScreen`, investorStatement->`InvestorStatementScreen`, manageUsers->`ManageUsersScreen`, duePayments->`DuePaymentsScreen`, pendingRequests->`PendingRequestsScreen`, monthlyList->`MonthlyPaymentListScreen`, settings->`AdminSettingsScreen`.

## Cubit/state
None in this module. Uses `LoginCubit.logout()` (auth) and `getIt<LocalStorage>().getUserRole()`.

## Repository / API
None.

## Business rules / permissions (`AdminNavPermissions`)
- Roles: `Admin`, `SuperAdmin`, `FinancialManager`, `MarketingManager`. Web-login roles = these four; dropdown labels "Admin", "Super Admin", "Financial Manager", "Marketing Manager"; `apiRoleForWebLoginLabel` maps label -> API role (default Admin).
- `normalizeRole`: lowercase, whitespace removed.
- `allowedDrawerItems`: MarketingManager -> {pendingRequests}; FinancialManager -> {monthlyList}; SuperAdmin -> all items (explicit branch); Admin -> investors, fundingPayments, workProgress, manageUsers, duePayments, settings (the fallback minus `_adminHiddenItems` = dashboard, reports, staffReport, expectedVsActual, refundTermination, investorStatement; PM 2026-12-03, P1); otherwise (other, null) -> all items except pendingRequests and monthlyList (PM 2026-11-25, SA1; unchanged).
- Helpers: `isSuperAdmin`, `isAdmin` (exact normalised match); `canAccessPendingRequests` = MarketingManager or SuperAdmin; `canReviewPendingRequests` = MarketingManager or SuperAdmin (accept/reject payment requests, approve/reject block requests; SuperAdmin added 2026-12-03, P2); `canAccessMonthlyList` = FinancialManager or SuperAdmin; `canModifyMonthlyList` = FinancialManager or SuperAdmin (SuperAdmin added 2026-12-03, P2). Screens pass the resulting flag down as a required constructor bool; the API enforces the same rules.
- `defaultDrawerItem`: Marketing -> pendingRequests; Financial -> monthlyList; else dashboard when the role can open it, otherwise the first allowed item (Investors for Admin). Shell still falls back to the first allowed item if the default is not openable.
- Admin direct navigation: `_onSelect` ignores items the role cannot open and `_screenFor` returns an empty widget for them, so Admin cannot reach Dashboard or any Reports screen (the only `AdminNavigateNotification` sender is the Dashboard's quick actions). This is a UI rule: the API still authorises Admin on Dashboard/Report endpoints (P5). Unknown/null roles keep the old fallback (accepted risk P9).
- `_onSelect` ignores the already-selected item and items the role cannot open.
- Source comment: permissions are local "until backend permissions arrive".

## Workflow
1. Shell reads role from local storage and picks the default tab.
2. User clicks a drawer item -> `_onSelect` -> `setState`; the screen's `isActive` flips and it (re)loads.
3. Logout: confirm dialog -> `LoginCubit.logout()` -> `pushAndRemoveUntil(LoginScreen(home: AdminMainScreen()))`.

```mermaid
flowchart TD
  A[AdminMainScreen init] --> B{role}
  B -->|MarketingManager| P[Pending Requests]
  B -->|FinancialManager| M[Monthly List]
  B -->|SuperAdmin| D[Dashboard]
  B -->|Admin| I[Investors]
  D -->|drawer or quick action| X{canOpen?}
  X -->|yes| S[IndexedStack index change]
  X -->|no| N[ignored]
  S --> L[Screen isActive true -> reload]
```

## Navigation
In: after login (`LoginScreen(home: AdminMainScreen())`). Out: logout to `LoginScreen`.

## Dependencies
All admin module screens, auth (LoginCubit, LoginScreen), core (LocalStorage, service_locator, AdminFooter, logout dialog).

## Unclear
- Whether every screen reloads on `isActive` transition identically - see per-module docs.
- Backend-driven permissions are not implemented; Unclear - needs human clarification on planned model.
