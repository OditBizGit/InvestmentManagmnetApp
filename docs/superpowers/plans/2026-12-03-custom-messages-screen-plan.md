# Plan: Custom Messages screen

Spec: `docs/superpowers/specs/2026-12-03-custom-messages-screen-design.md` (decisions M1-M9). No schema, backend or DI change. PM-only gates: confirmation dialog answered (M1); no new table/technology; contract is PM-provided.

## Task 1 (frontend-developer, TDD) — status: pending
Order: tests first, then code.
1. Endpoint constant `sendAnnouncementToInvestors`.
2. Model + repository (+ tests T1-T9).
3. Cubit + sealed state (+ tests T10-T14).
4. Screen, form card, summary card, confirmation dialog (+ widget tests T15-T27).
5. Settings hub wiring: enum value, option card, `_showCustomMessages` flag, reset line in every other `_open*` and `_backToSettings` (+ tests T28-T30).
6. Logging via `appLog` (+ tests T31-T33).
Scope files: `lib/admin/settings/screens/custom_messages/**` (new), `lib/admin/settings/screens/settings/settings_screen.dart`, `lib/admin/settings/screens/settings/widgets/settings_option_cards.dart`, `lib/core/constants/api_endpoints.dart`, `test/admin/settings/custom_messages/**` (new) and an existing-settings test if one is extended. Nothing else.
Verify: targeted tests + `flutter analyze` (baseline 68 in lib, 0 in test).

## Task 2 (tester): `flutter analyze`, targeted tests with names, full `flutter test` (baseline: 4 pre-existing failures), manual-style widget checks T15-T30; no running against any server.
## Task 3 (qa-team-head): diff review + security check (logging, input handling, no secrets, no content in logs).
## Task 4 (Team Head): docs, phase report. Commit only on PM request.

## Test cases
| ID | Case | Expected |
|---|---|---|
| T1 | `SendAnnouncementRequest.toJson` | exactly `{subject, message}` and nothing else |
| T2 | `AnnouncementSummary.fromJson` full payload | all nine ints mapped |
| T3 | Missing / null fields | 0 |
| T4 | Numbers as strings / doubles | parsed to int |
| T5 | Repository success (fake Dio adapter) | POST to `/api/Announcement/SendToInvestors`, body exact, returns message + summary |
| T6 | `status:false` with message | throws `Exception(message)` |
| T7 | Non-Map body | throws invalid-response error |
| T8 | DioException with server `message` | that message surfaces |
| T9 | Timeout / no connection | network text surfaces |
| T10 | Cubit success | Sending -> Success(message, summary) |
| T11 | Cubit failure | Sending -> Failure(message) |
| T12 | `send()` while Sending | second call ignored, repository called once |
| T13 | Empty / whitespace subject or message | no repository call |
| T14 | Values are trimmed before the request | request has trimmed text |
| T15 | Empty form, tap Send | both field errors; no dialog; no API call |
| T16 | Only subject filled | message error; no call |
| T17 | Whitespace-only message | message error; no call |
| T18 | Valid form, tap Send | confirmation dialog appears |
| T19 | Dialog Cancel | no API call; form text kept |
| T20 | Dialog Send | exactly one API call |
| T21 | While request pending | spinner shown, button disabled, double tap = still one call, fields read-only |
| T22 | Success | toast with response message; nine labels and values shown in order; fields cleared |
| T23 | Failure | error toast; no summary; text kept; can retry |
| T24 | Second send after success | previous summary cleared while sending |
| T25 | Message field is multiline | `maxLines`/`minLines` > 1, keyboard newline works |
| T26 | Wide (1400x900) layout | no overflow |
| T27 | Narrow (< 980) layout | no overflow, stacked |
| T28 | Settings hub shows "Custom Messages" card | present |
| T29 | Tap card | screen opens; "Back to Settings" returns to hub |
| T30 | Each other Settings option still opens and returns (regression) | unchanged |
| T31 | `appLogSinkOverride` capture (set `appLogEnabledOverride = true`, reset both overrides in tearDown) during a successful send AND a failed send | success: lengths/counts; failure: HTTP status only, no body |
| T32 | Captured logs never contain the typed subject/message (distinctive strings) NOR a distinctive server response `message` | pass |
| T33 | `no_sensitive_logging_test` offender list for `custom_messages/**` | none; total failures stay 2 (pre-existing) |
| T34 | Dispose the cubit / leave the screen mid-request, then complete the call | no exception, no emit after close |
| T35 | Success with `data` null or not a Map | message shown, "Summary not returned by the server.", no summary card, no zeros |
| T36 | Success with empty/missing `message` | toast "Announcement sent." |
| T37 | Pascal-case keys: summary (`EmailsSent`...), envelope (`Message`, `Data`, `Status`), DioException body `Message` | parsed correctly |
| T38 | Send timeout (`receiveTimeout`) | "may still be sending" message, text kept; request `options.receiveTimeout` = 120 s |
| T39 | Fast double tap on Send before the dialog opens; double tap on the dialog's Send | one dialog, one API call |
| T40 | Dialog dismissed by tapping outside | treated as Cancel, no API call |
| T41 | "Back to Settings" while sending | disabled |
| T42 | Hub regression: open and return from every visible option (Create Project, Staff and Allocation, Add Admin, User Complaints, Investor Rating) | works; uses fake `Dio` and `InvestorsRepository` in getIt as in `create_project_screen.dart:164` |

Amendments: **T5** also checks method POST, JSON content type and that `options.data` equals exactly `{subject, message}`. **T8** also covers PascalCase `Message`. **T26/T27** run at 1024 and 1400 wide and at about 900 (stacked). **T19/T21/T39** as above. Test infrastructure: Dio fake adapter as in `investors_repository_timeout_test`, getIt Dio as in `collection_aging_fakes.registerDeps`, Sizer wrapper, `toastification.dismissAll` plus a 4 s pump.
