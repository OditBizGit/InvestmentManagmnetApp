# Plan: role permissions (SuperAdmin actions, Admin restrictions)

Spec: `docs/superpowers/specs/2026-12-03-role-permissions-superadmin-admin-design.md` (decisions P1-P7). No schema, API or backend change. PM-only gates: Reports scope answered (P1); no new table/technology/UI.

## Task 1 (frontend-developer, TDD) — status: pending
1. Tests first (update the old view-only expectations, add new): see cases below.
2. Edit `lib/admin/navigation/admin_nav_permissions.dart` only (plus tests). If a SuperAdmin-only "view only" string or role check is found in the Pending Requests / Monthly List screens, report it instead of widening scope (Team Head decides).
3. `flutter analyze` (baseline 68 in lib, 0 in test) and the targeted tests.
Scope files: `lib/admin/navigation/admin_nav_permissions.dart` (logic); comment-only edits in `lib/admin/pending_requests/screens/pending_requests/pending_requests_screen.dart`, `.../widgets/pending_request_card.dart`, `pending_requests_list_section.dart`, `pending_requests_overview_section.dart`, `terminated_investors_section.dart`, `.../review_request/review_request_screen.dart`, `lib/admin/monthly_payment_list/screen/monthly_payments_list_screen.dart`, `.../widgets/montly_payment_table.dart` (only where a comment says SuperAdmin is view-only/read-only); tests under `test/admin/navigation/`, `test/admin/pending_requests`, `test/admin/monthly_payment_list`.
Existing tests to UPDATE (they assume Admin has Dashboard/Reports or SuperAdmin is view-only): `test/admin/navigation/admin_nav_permissions_test.dart` (U1 comment, U4, U6, U7-modify, U8, U10 Admin-has-Dashboard, default-item Admin test), `reports_drawer_tap_test.dart` (lines ~30, 49: taps Reports as Admin -> use SuperAdmin), `reports_navigation_test.dart` (~16, 43: Admin opens reports -> use SuperAdmin, add the Admin negative), `environment_label_drawer_test.dart` T8 (~48, 105: finds "Dashboard" as Admin -> use SuperAdmin). `pending_requests_readonly_test` and `monthly_payment_table_readonly_test` are flag-based and unaffected.

## Task 2 (tester): `flutter analyze`, targeted tests with names (stdout only, no redirects), full `flutter test` (baseline +493 -4: `no_sensitive_logging_test` x2, `team_overview_data_test` x2), verify each of the four roles by test evidence (T1-T20).
## Task 3 (qa-team-head): diff review, search for other role/"view only" logic that could override, security check.
## Task 4 (Team Head): docs, phase report. Commit only on PM request.

## Test cases
| ID | Case | Expected |
|---|---|---|
| T1 | `allowedDrawerItems('Admin')` | = old fallback minus {dashboard, reports, staffReport, expectedVsActual, refundTermination, investorStatement}; contains investors, fundingPayments, workProgress, manageUsers, duePayments, settings; no pendingRequests/monthlyList |
| T2 | `allowedDrawerItems(null)` and `('Unknown')` | unchanged old fallback (includes dashboard and all reports) |
| T3 | `allowedDrawerItems('SuperAdmin')`, `'MarketingManager'`, `'FinancialManager'` | unchanged (all / {pendingRequests} / {monthlyList}) |
| T4 | Normalisation: 'admin', 'ADMIN', ' Admin ', 'Admin ' behave as Admin; 'Super Admin'/'superadmin' as SuperAdmin | pass |
| T5 | `defaultDrawerItem('Admin')` = investors and `canOpen(it,'Admin')` true; SuperAdmin still dashboard; Marketing/Financial unchanged | pass |
| T6 | `canOpen(dashboard\|reports\|staffReport\|expectedVsActual\|refundTermination\|investorStatement, 'Admin')` | false for all six; true for every other role that previously had them |
| T7 | `canReviewPendingRequests`: MarketingManager and SuperAdmin true; Admin, FinancialManager, null, 'Investor', 'Unknown' false | pass |
| T8 | `canModifyMonthlyList`: FinancialManager and SuperAdmin true; Admin, MarketingManager, null, 'Investor', 'Unknown' false | pass |
| T9 | `canAccessPendingRequests` / `canAccessMonthlyList` unchanged for all roles | pass |
| T10 | `AdminSideDrawer.destinationsForRole('Admin')`: no "Dashboard", no "Reports" group; has Investors, Payments, Work Progress, Investor Management group, Settings | pass |
| T11 | `destinationsForRole('SuperAdmin')`/null: Dashboard and Reports group (5 children) present; managers keep a single item | pass |
| T12 | Pending Requests screen as SuperAdmin: accept/reject payment buttons enabled and wired to the same cubit calls as MarketingManager; block-request approve/reject and Terminated tab actions enabled; subtitle/text not view-only | pass |
| T13 | Pending Requests as Admin / FinancialManager: access denied (unchanged); as MarketingManager unchanged | pass |
| T14 | Monthly List as SuperAdmin: table not read-only, approve/reject/approve-all shown and handlers run; as FinancialManager unchanged; as Admin / MarketingManager access denied | pass |
| T15 | Shell as Admin: `AdminMainScreen` opens on Investors (not Dashboard); drawer has no Dashboard/Reports | pass |
| T16 | Shell as Admin: `AdminNavigateNotification(dashboard)` and `(reports)` (and the other four report items) are ignored; selected item unchanged; hidden screens not built | pass |
| T17 | Shell as SuperAdmin still opens on Dashboard and can navigate to Reports | pass |
| T18 | Old expectations that said SuperAdmin is view-only (U1 comment, U6, U7 `canModifyMonthlyList`, U8) updated, none left asserting the old behaviour | pass |
| T19 | Repo-wide grep: no other role-based gate on these screens (`isSuperAdmin`, role string compares) outside `AdminNavPermissions` and login | reported |
| T20 | Updated tests (`reports_drawer_tap_test`, `reports_navigation_test`, `environment_label_drawer_test`) and untouched `settings_hub_test` | pass with the new rules; each Reports/Dashboard assertion now uses SuperAdmin, plus an Admin negative |
| T21 | `isAdmin` exact normalised equality: `isAdmin('SuperAdmin')`, `isAdmin('Super Admin')`, `isAdmin('Marketing Manager')` false; `allowedDrawerItems(' admin ')` equals the Admin set | pass |
| T22 | `defaultDrawerItem`: Admin -> investors (derived from `canOpen(dashboard)`), SuperAdmin/null/unknown -> dashboard, Marketing -> pendingRequests, Financial -> monthlyList | pass |
| T23 | Role-to-flag wiring: pump `PendingRequestsScreen` and `MonthlyPaymentListScreen` with role SuperAdmin in a fake `LocalStorage` (getIt: LocalStorage, catch-all fake `Dio`, `InvestorPaymentRepository`, needed repositories) — action buttons present incl. Terminated tab and Approve All; role Admin -> access denied | pass |
| T24 | Shell (T15/T16) pumped as Admin with getIt fakes (LocalStorage, catch-all `Dio`, `InvestorsCubit`, `InvestorsRepository`, `InvestorPaymentRepository`): `find.byType(AdminHomeScreen)` and the five report screen types find nothing; `IndexedStack.index == AdminDrawerItem.investors.index`; no request to Dashboard/Report endpoints | pass |
| T25 | T17 (SuperAdmin shell) is covered as a unit test (`defaultDrawerItem`, `destinationsForRole`, `canOpen`) rather than a full shell pump | pass |
| T26 | Comment-only edits: `git diff` of the eight files shows only comment lines changed | reported |
