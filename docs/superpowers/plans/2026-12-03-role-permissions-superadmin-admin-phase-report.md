# Phase report: role permissions (SuperAdmin actions, Admin restrictions)

Date: 2026-12-03. Branch `updations-03/12/2026`. Spec/plan: `docs/superpowers/specs|plans/2026-12-03-role-permissions-superadmin-admin-*.md`.

## Status: code, tests, QA and security review done. PM check with real logins and backend confirmation pending. Not committed.

## What changed
- `lib/admin/navigation/admin_nav_permissions.dart` (the only logic file): `isAdmin`; Admin branch = old fallback minus Dashboard and the whole Reports group (Overview, Staff Report, Expected vs Actual, Refunds & Terminations, Investor Statement); `defaultDrawerItem` = Dashboard if allowed, else the first allowed item (Investors for Admin); `canReviewPendingRequests` and `canModifyMonthlyList` now include SuperAdmin.
- Comment-only edits (verified by `git diff -U0`) in 8 Pending Requests / Monthly List files that still called SuperAdmin view-only.
- No change to the shell, drawer, screens' logic, models, cubits, endpoints, Dio, DI, UI or copy.
- Tests: updated the old-rule tests (`admin_nav_permissions_test`, `reports_drawer_tap_test`, `reports_navigation_test`, `environment_label_drawer_test` T8) and added `pending_requests_role_wiring_test`, `monthly_list_role_wiring_test`, `admin_shell_admin_role_test`, `test/admin/role_wiring_fakes.dart`.
- Docs: `DECISIONS.md` (P1-P9), `modules/ADMIN_NAVIGATION.md`, `ADMIN_PENDING_REQUESTS.md`, `ADMIN_MONTHLY_PAYMENT_LIST.md`, `ADMIN_REPORTS.md`, `ADMIN_DASHBOARD.md`, `AUTHENTICATION.md`, `FEATURE_MODULES.md`.

## Result by role
| Role | Pending Requests | Monthly List | Dashboard | Reports |
|---|---|---|---|---|
| SuperAdmin | open + accept/reject payment, approve/reject block, Terminated tab actions | open + approve/reject, Approve All | yes (unchanged) | yes (unchanged) |
| MarketingManager | unchanged | no | no | no |
| FinancialManager | no | unchanged | no | no |
| Admin | no (unchanged) | no (unchanged) | **no** | **no** (all 5) |
| null / unknown | no | no | yes | yes (old fallback, unchanged) |
Admin keeps Investors, Payments, Work Progress, Manage Users, Due Payments and Settings, and opens on Investors. Direct navigation as Admin (`AdminNavigateNotification`, `_onSelect`, `_screenFor`, IndexedStack index) cannot reach Dashboard or Reports; the hidden screens are not built and make no requests (shell test).

## Evidence
- TDD: new tests ran red first (+72 -12 before the logic change).
- `flutter analyze`: 68 in lib, 0 in test = baseline.
- Targeted: navigation + pending requests + monthly list 105/105 (Tester); with settings and the label test 187/187 (Team Head re-run after the fix round). Navigation folder run twice, same result.
- Full `flutter test` (Tester, before the fix round): +520 -4 (baseline +493 -4; +27 new passing). The four failures are the pre-existing ones (`no_sensitive_logging_test` x2, `team_overview_data_test` x2); none in changed files.
- QA Team Head: Ready; two Minor nits (stale comment, vacuous endpoint check in T24) fixed by the developer and re-verified. Security: client-side only, nothing logged, no secrets.

## Things the PM should know
1. **UI rule only (P5)**: Admin can still call the Dashboard and Report APIs; the API still authorises Admin there. Hiding is not a security boundary.
2. **SuperAdmin API support unverified (P7)**: on the local backend branch (`feature/high-priority-reports`), `ReviewPaymentRequest` and `ReviewBlockRequest` allow only MarketingManager and `ReviewPaymentVerification` only FinancialManager. You said SuperAdmin authorization is done; if the server you test against lacks it, the buttons show but the API answers 403 and the existing error message appears (fails closed).
3. **Unknown/missing roles keep Dashboard and Reports (P9)**, per "other roles keep existing permissions". Admin login only allows the four known roles, so this should not occur after login.
4. Shell test for SuperAdmin is unit-level only (not a full shell pump).
5. Not run: the real app with real logins for the four roles. Please check each role once.

Usage: developer 158k tokens, tester 41k, QA 43k, architect 60k, QA plan check 59k.
