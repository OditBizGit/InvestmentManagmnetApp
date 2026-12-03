# Role permissions: SuperAdmin actions, Admin restrictions

Date: 2026-12-03. Branch `updations-03/12/2026`. Module: `lib/admin/navigation/admin_nav_permissions.dart` (single source of truth) and its consumers.

## Request (PM)
1. SuperAdmin gets the same actions as MarketingManager on **Pending Requests** and as FinancialManager on **Monthly List** (today both are view-only for SuperAdmin).
2. Admin loses **Dashboard** and **Reports** (navigation hidden, and not reachable by direct navigation or other frontend paths). Other roles and Admin's other screens unchanged.
3. Frontend only: no API, endpoint, request/response or backend authorization change; reuse the existing permission structure; no duplicated logic; preserve the UI.

PM answer (2026-12-03): "Reports" means the whole drawer Reports group (Overview, Staff Report, Expected vs Actual, Refunds & Terminations, Investor Statement), not only Overview.

## Findings (current code)
- `AdminNavPermissions` (`allowedDrawerItems`, `defaultDrawerItem`, `canOpen`, `canAccessPendingRequests`, `canReviewPendingRequests`, `canAccessMonthlyList`, `canModifyMonthlyList`, `isSuperAdmin`, `isMarketingManager`, `isFinancialManager`) decides everything.
  - MarketingManager -> {pendingRequests}; FinancialManager -> {monthlyList}; SuperAdmin -> all items; Admin, null and unknown roles -> all items except pendingRequests and monthlyList (shared fallback helper).
  - `canReviewPendingRequests` = MarketingManager only; `canModifyMonthlyList` = FinancialManager only. These two flags are the "view-only" for SuperAdmin.
- Consumers (no role logic of their own beyond these helpers):
  - `AdminMainScreen`: `_onSelect` ignores items the role cannot open; `_screenFor` returns `SizedBox.shrink()` for them (so their fetches never run); initial tab = `defaultDrawerItem`, falling back to the first allowed item.
  - `AdminSideDrawer.destinationsForRole`: filters items and drops a group with no allowed child (so the Reports group disappears when all five reports are disallowed).
  - `PendingRequestsScreen`: `canAccessPendingRequests` gate, `canReview` passed down to cards, review screen, overview text, terminated investors tab (action callbacks all check `canReview`).
  - `MonthlyPaymentListScreen`: `canAccessMonthlyList` gate, `canModify` -> `readOnly` on the table and guards on every action handler.
- No other path navigates to Dashboard or Reports: `AdminNavigateNotification` is dispatched only from the Dashboard's quick actions (`dashboard_activity_section.dart`), which Admin can no longer see. Every other `getUserRole` read (splash, notifications, account monitor) is about routing/investor vs admin, not these screens.
- Backend (read-only check, local branch `feature/high-priority-reports`): `PaymentVerificationList/History` allow FinancialManager and SuperAdmin; `ReviewPaymentRequest` and `ReviewBlockRequest` are `MarketingManager` only; `ReviewPaymentVerification` is `FinancialManager` only. The PM says SuperAdmin authorization is already implemented; it is not visible on this local branch, so it cannot be verified here. Admin still passes the API checks for Dashboard and Reports endpoints, so hiding them for Admin is a UI rule, not a security boundary.
- Existing tests that encode the old rules: `test/admin/navigation/admin_nav_permissions_test.dart` (U1, U4, U6, U7, U8, U10), plus any pending-requests / monthly-list tests that assume SuperAdmin is view-only.

## Design (minimal, all in `admin_nav_permissions.dart`)
- Add `isAdmin(role)` (same normalisation as the other role helpers) and a private set of Admin-hidden items: `dashboard`, `reports`, `staffReport`, `expectedVsActual`, `refundTermination`, `investorStatement`.
- `allowedDrawerItems`: new explicit Admin branch = the existing fallback set minus the hidden items. Null/unknown roles keep the existing fallback unchanged. Other branches unchanged.
- `defaultDrawerItem`: Marketing and Financial unchanged; otherwise `dashboard` if `canOpen(dashboard, role)`, else the first allowed item (Investors for Admin). SuperAdmin and null/unknown still get Dashboard. Derived from the same set, nothing hard-coded for Admin.
- Comment-only edits (no logic) where code comments still call SuperAdmin view-only: `pending_requests_screen.dart`, `pending_request_card.dart`, `pending_requests_list_section.dart`, `pending_requests_overview_section.dart`, `terminated_investors_section.dart`, `review_request_screen.dart`, `monthly_payments_list_screen.dart`, `montly_payment_table.dart`.
- Existing tests that assume the old rules are updated (not "kept passing"): `admin_nav_permissions_test.dart` (U1 comment, U4, U6, U7 modify, U8, U10, default-item test), `reports_drawer_tap_test.dart` and `reports_navigation_test.dart` (use SuperAdmin where they need Reports/Dashboard, add the Admin negative), `environment_label_drawer_test.dart` T8 (the "Dashboard" lookup; use SuperAdmin or an Admin-neutral assertion).
- Risk accepted (P3): an unknown or missing stored role still sees Dashboard and Reports, because the PM said other roles keep their existing permissions; `splash_screen.dart` opens the admin shell for any valid admin session, but admin login only allows the four roles, so a null role should not occur after login.
- `canReviewPendingRequests`: MarketingManager **or SuperAdmin**. `canModifyMonthlyList`: FinancialManager **or SuperAdmin**. Update the doc comments ("view-only" wording).
- No change to `AdminMainScreen`, `AdminSideDrawer`, the two screens, models, repositories, endpoints, Dio or DI: the existing `canOpen` guards and the flags passed down already apply the new rules. Screens whose copy depends on `canReview` (subtitles, access-denied text) switch automatically for SuperAdmin; any SuperAdmin-only "view only" text found by QA is a finding.

Resulting matrix (items the role can open / actions):

| Role | Dashboard | Reports group (5) | Pending Requests | Monthly List | Other items |
|---|---|---|---|---|---|
| SuperAdmin | yes | yes | open + review (accept/reject payment, approve/reject block) | open + approve/reject | all |
| MarketingManager | no | no | open + review (unchanged) | no | none |
| FinancialManager | no | no | no | open + approve/reject (unchanged) | none |
| Admin | **no** | **no** | no (unchanged) | no (unchanged) | Investors, Payments, Work Progress, User Management group, Settings (unchanged) |
| null / unknown | yes | yes | no | no | unchanged fallback |

## Decisions
| # | Decision | Approved by |
|---|---|---|
| P1 | Admin loses Dashboard and the whole Reports group (all five report screens) | PM (2026-12-03) |
| P2 | SuperAdmin gets Marketing's Pending Requests actions and Financial's Monthly List actions (review/modify flags include SuperAdmin); this supersedes the view-only parts of the 2026-11-25 SuperAdmin decisions (SA1-SA10 in this file) | PM (2026-12-03) |
| P3 | Only the explicit `Admin` role changes; null/unknown roles keep the existing fallback set | Team Head |
| P4 | Admin's landing tab = Dashboard if allowed, else the first allowed item (Investors for Admin); derived, not hard-coded | Team Head (Architect) |
| P5 | Frontend only; Admin's API access to Dashboard/Reports endpoints is unchanged, so this is not a security boundary | Team Head (reported to PM) |
| P6 | All role rules stay in `AdminNavPermissions`; no role checks added to screens; existing `canOpen` guards cover direct navigation | Team Head |
| P8 | Comment-only edits in the Pending Requests / Monthly List files that still describe SuperAdmin as view-only (no logic change) | Team Head (Architect + QA) |
| P9 | Null/unknown-role fail-open is an accepted, reported risk (PM: other roles keep existing permissions) | Team Head (reported to PM) |
| P7 | Open risk: the local backend branch authorises Review endpoints for MarketingManager/FinancialManager only; SuperAdmin API support is per the PM and unverified here; if missing the API answers 403 and the UI shows the error (fails closed) | Team Head |

## Acceptance criteria
1. SuperAdmin on Pending Requests: Accept/Reject payment, Approve/Reject block request and the Terminated tab actions are enabled and call the same cubit methods as for MarketingManager. On Monthly List: approve/reject and bulk actions enabled as for FinancialManager. No view-only text remains for SuperAdmin.
2. Admin: no Dashboard item and no Reports group in the drawer; opens on Investors; cannot open Dashboard or any report through `AdminNavigateNotification`/`_onSelect` or an index change; the hidden screens are not built (no fetch).
3. Admin still has Investors, Payments, Work Progress, Manage Users, Due Payments, Settings; still has no Pending Requests or Monthly List.
4. MarketingManager, FinancialManager and SuperAdmin (Dashboard, Reports, all other items) keep exactly their current access; null/unknown roles unchanged.
5. API calls, endpoints, models and UI design unchanged; `flutter analyze` adds no new issues; `flutter test` adds only passing tests and updates the old view-only expectations; docs updated.
