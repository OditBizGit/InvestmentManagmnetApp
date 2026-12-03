# Custom Messages screen (Admin Settings)

Date: 2026-12-03. Branch `updations-03/12/2026`. Module: `lib/admin/settings/screens/custom_messages/` (new) plus the Settings hub.

## Request (PM)
Add a **Custom Messages** option to Admin Settings that opens a separate screen with a required Subject field, a required multiline Message field and a **Send Announcement** button. It calls `POST /api/Announcement/SendToInvestors` with `{ "subject": "...", "message": "..." }`, shows a loader, blocks duplicate submits, shows the response message (success) or an error (failure), and shows a nine-line sending summary from `data`. Cubit/BLoC, existing Dio + DI, `appLog` request/response logging, no Riverpod, no change to unrelated screens.

## Findings
- **Settings hub** (`settings/settings_screen.dart`): a card menu (`SettingsOptionCards`, enum `SettingsOptionType`) that swaps in a sub-screen with one `_show*` boolean per screen; every `_open*` method resets all the other flags, and each sub-screen gets `onBack`. A new option needs: enum value, card entry, flag, `_openCustomMessages`, the reset line in every other `_open*` and in `_backToSettings`, and the build branch.
- **Closest pattern**: `create_admin/` (screen provides `RepositoryProvider(CreateAdminRepository(dio: getIt<Dio>()))` + `BlocProvider`; private breadcrumb header "Settings > X" with "Back to Settings"; form card using `add_investor_form_cards.dart` field widgets; `AppToast` for results). Settings features are not registered in get_it, so none is added here either.
- **Endpoints** live in `lib/core/constants/api_endpoints.dart`. No `Announcement` constant exists.
- **Logging rule**: `test/core/no_sensitive_logging_test.dart` forbids log calls containing `response.data`, `.toJson()`, `Authorization`, passwords etc., and raw `log(`. The shared Dio interceptor already logs a redacted request/response line (`requestLogLine`, `responseLogLine`). Announcement text is investor-facing content typed by an admin; it must not be written to logs.
- **Access**: Settings is visible to Admin and SuperAdmin only (`admin_nav_permissions.dart`). No change.
- **Backend**: the local backend repo (`investmentmanagmentAppApi`, branch `feature/high-priority-reports`) has no Announcement code, so the contract below cannot be checked locally. It is built exactly as the PM wrote it.
- Existing failures in `no_sensitive_logging_test` (2) and `team_overview_data_test` (2) predate this task; the new code must add no new offender.

## Design
Files (feature layout `lib/admin/settings/screens/custom_messages/`):

| File | Content |
|---|---|
| `model/announcement_model.dart` | `SendAnnouncementRequest{subject, message}` (`toJson` -> exactly `{"subject":..,"message":..}`); `AnnouncementSummary` (nine int fields from `activeInvestors, emailsSent, emailsFailed, emailsSkipped, inAppNotificationsSaved, pushDevicesAttempted, pushDevicesSucceeded, investorsWithNotificationFailure, investorsWithIncompletePush`; missing/null/num-as-string parse to 0, camel or Pascal keys); `SendAnnouncementResponse{status, message, code, data}` |
| `repository/announcement_repository.dart` | `AnnouncementRepository({required Dio dio})`, `sendToInvestors(request)`: POST `ApiEndpoints.sendAnnouncementToInvestors` (`/api/Announcement/SendToInvestors`); body must be a Map; `status != true` -> `Exception(message or fallback)`; DioException -> server `message` if present else `ApiErrorMessage`-style network text; `appLog` of metadata only (see Logging) |
| `cubit/custom_messages_cubit.dart` + `_state.dart` | sealed states `CustomMessagesInitial`, `CustomMessagesSending`, `CustomMessagesSuccess(message, summary)`, `CustomMessagesFailure(message)`; `send(subject, message)` returns immediately if already `Sending` (duplicate guard); trims both values; empty after trim -> no API call |
| `screen/custom_messages_screen.dart` | `CustomMessagesScreen({onBack})`; local `RepositoryProvider` + `BlocProvider` (as Create Admin); private breadcrumb header "Settings > Custom Messages" + "Back to Settings"; form card (Subject text field, Message multiline text area, both required); **Send Announcement** button; confirmation dialog; summary card; responsive like Create Admin (stack below ~980 px) |
| `screen/widgets/` | form card, summary card (small, private to the feature) |

Other edits: `api_endpoints.dart` (+1 constant), `settings_option_cards.dart` (+`SettingsOptionType.customMessages`, card "Custom Messages" / "Send an announcement to all active investors", `Icons.campaign_rounded` with existing card colours), `settings_screen.dart` (flag + open/reset + build branch). No get_it, Dio, interceptor or permission change.

Behaviour:
1. Tap **Send Announcement** -> `Form.validate()`: Subject and Message required (whitespace-only is empty). Invalid: field errors, no dialog, no API call.
2. Valid -> confirmation dialog "Send to all active investors?" (Cancel / Send, existing confirm-dialog style). Cancel: nothing happens.
3. Send -> cubit `Sending`: button shows a spinner and is disabled, fields read-only; a second tap or second `send()` is ignored until the call ends.
4. Success (`status == true`): toast with the response `message` (fallback "Announcement sent."), nine-row **Sending Summary** card shown from `data`, Subject and Message fields cleared. Failure: error toast with the server message or a network-aware text; the form keeps the typed text so the admin can retry; no summary shown. Starting a new send clears the previous summary.
5. Summary labels, in order: Active Investors, Emails Sent, Emails Failed, Emails Skipped, In-App Notifications Saved, Push Devices Attempted, Push Devices Succeeded, Investors With Notification Failure, Investors With Incomplete Push.

Safety additions (architect + QA review, decisions M10-M16):
- **Timeout / duplicate broadcast**: the shared Dio has a 30 s `receiveTimeout`; a mass send can take longer, and a retry after a timeout could send the announcement twice. The announcement POST uses a per-request `Options(receiveTimeout: Duration(seconds: 120))` (same technique as `due_payments_repository.dart` / `investors_repository.dart`; the global Dio is not changed). A timeout shows "The announcement may still be sending. Check with the investors or the server before sending again." instead of the generic network text.
- **Errors**: the cubit maps errors with `ApiErrorMessage.from(e, fallback: 'Failed to send announcement.')`, like the other cubits (not Create Admin's private helper). The repository checks `status`, throws `Exception(message)` for `status != true`, and rethrows `DioException`.
- **Casing**: envelope and summary keys are read in camelCase or PascalCase (`Message`, `Data`, `Status`, `EmailsSent`, ...), numbers may be int, double or numeric strings.
- **Success without usable `data`** (null or not a Map): show the response message and the note "Summary not returned by the server."; no summary card, no zeros.
- **Success without `message`**: toast "Announcement sent."
- **Double dialog / double tap**: the button is disabled while the confirmation dialog is open and while sending; dismissing the dialog by tapping outside counts as Cancel.
- **Leaving mid-send**: "Back to Settings" is disabled while sending; the cubit checks `isClosed` after the await and the screen checks `mounted` after the dialog.
- **Hub**: keep one `_show*` boolean per screen; add the `_onOptionSelected` branch for `customMessages`; replacing the flags with a single enum is a separate future ADR (not done here).
- **Logs**: never `appLog('... $e')` with an exception (its text can be the server message), never `request.toJson()`, `response.data` or the response `message` inside any log call.

Logging (`appLog` only; never `log(`/`print`):
- Before: `Announcement send: subjectLength=<n> messageLength=<n>`.
- After: `Announcement send result: status=<bool> code=<int> activeInvestors=<n> emailsSent=<n> emailsFailed=<n> emailsSkipped=<n> notificationsSaved=<n> pushAttempted=<n> pushSucceeded=<n>` (and the same style line on failure with the HTTP status, never the body).
- Never log the subject, the message, `request.toJson()`, `response.data` or the response `message`. The existing interceptor already logs the redacted request/response lines.

## Decisions
| # | Decision | Approved by |
|---|---|---|
| M1 | Confirmation dialog before sending to all investors | PM (2026-12-03) |
| M2 | Request logging records lengths and counts only, not the announcement text or bodies (project rule: `no_sensitive_logging_test`, SECURITY.md); satisfies "request and response logging with `appLog`" | Team Head (reported to PM) |
| M3 | Local `RepositoryProvider`/`BlocProvider` in the screen, no get_it registration (as Create Admin) | Team Head (Solution Architect check) |
| M4 | Sealed cubit states Initial / Sending / Success / Failure | Team Head |
| M5 | Trim both values before validating and sending; no length limits invented (backend validates) | Team Head |
| M6 | On success clear the form and show the summary; on failure keep the text | Team Head |
| M7 | The PM's text spec plus reuse of existing Settings card, breadcrumb and form components is the design source (no new asset/colour/component) | Team Head |
| M8 | Settings access unchanged (Admin and SuperAdmin) | Team Head |
| M10 | Per-request `receiveTimeout` 120 s for the announcement POST; global Dio unchanged. Value is a single constant, easy to change | Team Head (Architect); PM may adjust |
| M11 | Timeout shows a "may still be sending, check before sending again" message | Team Head (Architect) |
| M12 | Errors mapped in the cubit with `ApiErrorMessage.from(..., fallback: 'Failed to send announcement.')` | Team Head (Architect) |
| M13 | Success without usable `data`: show the message plus "Summary not returned by the server.", no zeros | Team Head (QA question; chosen over zeros because zeros would read as "nobody received it") |
| M14 | Button disabled during the dialog and the send; outside-tap on the dialog = Cancel; Back disabled while sending; `isClosed`/`mounted` guards | Team Head (Architect + QA) |
| M15 | Hub keeps one `_show*` flag per screen; single-enum refactor deferred to a future ADR | Team Head (Architect) |
| M16 | Key casing: camelCase or PascalCase accepted; numbers int/double/numeric string | Team Head (QA) |
| M9 | Contract is PM-provided; the local backend has no Announcement code, so it cannot be verified locally and the app is not run against any server | Team Head (open risk reported to PM) |

## Acceptance criteria
1. Settings shows a **Custom Messages** card; tapping opens the new screen; "Back to Settings" and the other five options still work.
2. Subject and Message are required (trimmed); empty fields block the send with no API call.
3. The POST body is exactly `{"subject": "...", "message": "..."}` to `/api/Announcement/SendToInvestors`.
4. A confirmation dialog precedes the call; Cancel sends nothing.
5. While sending: loader, disabled button, no duplicate request (UI and cubit).
6. Success shows the response message and all nine summary values (or the "Summary not returned" note when `data` is unusable); failure shows an error message and keeps the form text; a timeout shows the "may still be sending" message and keeps the text.
7. `appLog` lines contain no subject/message text, no `response.data`/`toJson()`; `no_sensitive_logging_test` gains no new offender.
8. Layout does not overflow at web/desktop widths (>= 1024) or when narrow (< 980).
9. `flutter analyze` adds no new issues; `flutter test` adds only passing tests; docs updated (`ADMIN_SETTINGS.md`, `API_INTEGRATION.md`, `DATA_MODELS.md`, `DOC_COVERAGE.md`, `DECISIONS.md`).
