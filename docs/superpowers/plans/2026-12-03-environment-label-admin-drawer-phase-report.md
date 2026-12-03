# Phase report: environment label in the Admin Side Drawer

Date: 2026-12-03. Branch `updations-03/12/2026`. Spec/plan: `docs/superpowers/specs|plans/2026-12-03-environment-label-admin-drawer-*.md`.

## Status: code, tests, QA and security review done. PM visual check and commit pending.

## What changed
- `lib/core/network/service_locator.dart`: `kLiveBaseUrl`, `kDummyBaseUrl`, `kBaseUrl = kDummyBaseUrl` (same name, type and value as before), `environmentLabelFor()` (ignores trailing `/` and case), `kEnvironmentLabel`. The old commented-out URL line is gone.
- `lib/admin/navigation/admin_side_drawer.dart`: optional `environmentLabel` parameter (omitted = active label, explicit null = none); small muted text under the logo in the expanded drawer only, styled like the version label.
- Tests: `test/core/environment_label_test.dart`, `test/admin/navigation/environment_label_drawer_test.dart`.
- Docs: `DECISIONS.md` (E1-E8), `CONFIGURATION.md`, `modules/ADMIN_NAVIGATION.md`.
- No API, Dio, DI or backend change. No DB work.

## Evidence
- TDD: both test files failed to compile before implementation, then passed.
- `flutter analyze`: 68 issues in lib, 0 in test = baseline, nothing new.
- Targeted: 31/31 passed (T1-T4, T6-T10, plus the existing navigation tests T5). Team Head re-ran the drawer tests with names: T1, T2, T3, T6, T8, T9 pass.
- Full `flutter test`: 431 passed, 4 failed, all in files this change does not touch: `no_sensitive_logging_test` (2: log calls in funding_payments, investor_rating, login repositories) and `team_overview_data_test` (2: TC-2 doctors panel / advisory committee). Not verified against HEAD (no stash); the tests do not reference `kBaseUrl`, the drawer or `service_locator.dart`. Open, not caused by this change.
- QA Team Head: Ready. Security: no secrets or logging added; URLs were already in source and remain cleartext http (existing finding C1 / D1).

## Incidents
- A stray `adm` appeared after `kBaseUrl = kDummyBaseUrl;` at 10:29 (after the developer finished; the source of the edit is unknown). It broke compilation, was removed at 10:31 and everything was re-run.
- `flutter` tooling modified `pubspec.lock` (`listen` removed, `test_api` 0.7.14 -> 0.7.12, Dart floor 3.13.0-0 -> 3.12.1) and two `windows/flutter/generated_*` files (include order only). Not part of this change. NOT reverted: the revert was blocked, so these three files are still modified and must be excluded from the commit or restored by the PM (`git checkout -- pubspec.lock windows/flutter/generated_plugin_registrant.cc windows/flutter/generated_plugins.cmake`).

## For the PM
- Dummy = `103.38.50.206:3061` (active now), Live = `maribell.mictco.com:3052`. To switch, point `kBaseUrl` at `kLiveBaseUrl`; the label follows.
- The nav list sits about one text line lower because of the label (approved decision E8).
- Not checked: the label in a running app (no run against any API, per rules). Please look at the expanded drawer once.
- Nothing committed or pushed.

Usage: developer 63k tokens, tester 39k + 48k + 50k, QA 21k + 27k, architect 35k.
