# Phase report: Custom Messages screen (Admin Settings)

Date: 2026-12-03. Branch `updations-03/12/2026`. Spec/plan: `docs/superpowers/specs|plans/2026-12-03-custom-messages-screen-*.md`.

## Status: code, tests, QA and security review done. PM visual check, backend contract check and commit pending.

## What changed
- New `lib/admin/settings/screens/custom_messages/` (model, repository, sealed cubit, screen, form card, summary card, confirm dialog).
- Settings hub: new "Custom Messages" card, flag, open/reset wiring (`settings_screen.dart`, `settings_option_cards.dart`); endpoint constant `sendAnnouncementToInvestors` (`api_endpoints.dart`).
- Tests: `test/admin/settings/custom_messages/*` and `test/admin/settings/settings_hub_test.dart` (T1-T42, TDD: failed to load/ran red first).
- Docs: `DECISIONS.md` (M1-M16), `modules/ADMIN_SETTINGS.md`, `API_INTEGRATION.md`, `DATA_MODELS.md`, `FEATURE_MODULES.md`.
- No Dio, interceptor, get_it, permission, backend or DB change; no new package.

## Behaviour
Subject + multiline Message (both required, trimmed) -> Send Announcement -> confirmation dialog (PM-approved) -> `POST /api/Announcement/SendToInvestors` `{subject, message}` -> spinner, button/fields/Back disabled, no duplicate request -> success toast with the response message, form cleared, nine-line Sending Summary; failure toast with the form text kept.

## Evidence
- `flutter analyze`: 68 in lib, 0 in test = baseline.
- `flutter test test/admin/settings`: 76/76 passed (Team Head run, expanded names; every T1-T42 has a named test, T26/T27 share one). Custom Messages folder run twice by the Tester: 54/54 both times.
- Full `flutter test`: +493 -4. The four failures are the pre-existing ones (`no_sensitive_logging_test` x2: funding_payments, investor_rating, login repositories; `team_overview_data_test` x2). None is in `custom_messages`.
- QA Team Head: Ready, no Blocker/Major/Minor. Security: nothing sensitive logged by the new code (only lengths, counters, HTTP status); no secrets; cleartext http setting unchanged.

## Decisions to know
- **Logging** (M2): you asked for request/response logging with `appLog`. It logs lengths, counters and HTTP status only, never the subject, message or response text, because the project's `no_sensitive_logging_test` and security rules forbid logging payloads/bodies.
- **Timeout** (M10/M11): the shared Dio times out at 30 s, and a mass send could take longer, which would show a failure and invite a duplicate send. This request uses a 120 s timeout (constant `AnnouncementRepository.receiveTimeout`, easy to change) and a timeout shows "The announcement may still be sending. Check ... before sending again."
- **No summary data** (M13): if the response has no usable `data`, the message is shown with "Summary not returned by the server." instead of zeros.

## Open items
1. **Backend contract unverified (M9)**: the local backend branch (`investmentmanagmentAppApi`, `feature/high-priority-reports`) has no Announcement code. The app follows your contract exactly; it was not run against any server. Please confirm the endpoint is deployed where you test.
2. PM visual check of the screen in the admin build (wide and narrow).
3. Pre-existing: `shared interceptor` logs the server error text on failed requests (approved in the security phase); not changed.
4. Working tree also still holds the uncommitted drawer-label change, and tool-modified `pubspec.lock` / `windows/flutter/generated_*` files (not part of either feature). Nothing is committed or pushed.

Usage: developer 190k tokens, tester 36k, QA 53k, architect 49k, QA plan check 34k.
