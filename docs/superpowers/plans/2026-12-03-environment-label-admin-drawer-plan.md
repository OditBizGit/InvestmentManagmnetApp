# Plan: environment label in the Admin Side Drawer

Spec: `docs/superpowers/specs/2026-12-03-environment-label-admin-drawer-design.md`. No schema, API or backend change; no PM-only gate left (Live/Dummy mapping answered).

## Task 1 (frontend-developer, TDD) — status: pending
1. Tests first:
   - `test/core/environment_label_test.dart`: `environmentLabelFor(kLiveBaseUrl) == 'Maribel Live'`; `environmentLabelFor(kDummyBaseUrl) == 'Maribel Dummy'`; unknown URL -> null; `kEnvironmentLabel == environmentLabelFor(kBaseUrl)`; `kBaseUrl` is one of the two constants.
   - `test/admin/navigation/environment_label_drawer_test.dart`: pump `AdminSideDrawer` (follow `reports_drawer_tap_test.dart` setup) expanded -> finds `kEnvironmentLabel` text; collapsed -> not found.
2. Implement in `service_locator.dart` and `admin_side_drawer.dart` per the spec design. Touch nothing else.
3. Run `flutter analyze` and the targeted tests.

## Task 2 (tester): run `flutter analyze` and the full `flutter test`, then execute T1-T9 evidence from the new test files. No source edits to switch URLs.
## Task 3 (qa-team-head): diff review against acceptance criteria + security check of the changed code.
## Task 4 (Team Head): docs (`CONFIGURATION.md`, `modules/ADMIN_NAVIGATION.md`, `DECISIONS.md`), phase report.

## Test cases
Drawer tests pass the label through the optional `environmentLabel` parameter (decision E6); no source edits to switch URLs.

| ID | Case | Expected |
|---|---|---|
| T1 | Drawer expanded, `environmentLabel: environmentLabelFor(kDummyBaseUrl)` | "Maribel Dummy" shown |
| T2 | Drawer expanded, `environmentLabel: environmentLabelFor(kLiveBaseUrl)` | "Maribel Live" shown |
| T3 | `collapsed: true, animate: false` | no label; logo tooltip "Maribel Wellness Centre" still present |
| T4 | `environmentLabelFor`: unknown URL -> null; known URL without trailing slash or in different case -> same label as the exact URL | normalised match |
| T10 | `environmentLabelFor(kBaseUrl)` is not null | a hand-typed unknown URL fails the test |
| T5 | Existing `reports_drawer_tap_test.dart`, `reports_navigation_test.dart`, `admin_nav_permissions_test.dart`, `flutter analyze` | no regression (tap targets still hit at 1400x900), no new issues |
| T6 | Drawer expanded, `environmentLabel: null` | neither "Maribel Live" nor "Maribel Dummy" shown |
| T7 | `expect(kBaseUrl, 'http://103.38.50.206:3061/')`, `expect(kBaseUrl, kDummyBaseUrl)`, `kEnvironmentLabel == environmentLabelFor(kBaseUrl)` | pins AC4 and derivation |
| T8 | Expanded drawer: label's top is below the logo image's bottom and above the first nav tile | label sits directly under the logo |
| T9 | Default (no parameter) expanded drawer shows `kEnvironmentLabel` | "Maribel Dummy" |
