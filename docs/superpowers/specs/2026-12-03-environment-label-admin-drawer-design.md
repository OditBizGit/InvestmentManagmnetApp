# Environment label in the Admin Side Drawer

Date: 2026-12-03. Branch: `updations-03/12/2026`. Modules: `lib/core/network/service_locator.dart`, `lib/admin/navigation/admin_side_drawer.dart`.

## Request (PM)
Show "Maribel Live" or "Maribel Dummy" under the Maribel logo in the Admin Side Drawer, derived from the configured base URL so it cannot drift from it. Keep all other UI, styling and API behaviour unchanged.

## Findings
- `service_locator.dart:40-41` holds two `kBaseUrl` lines; one is commented out and is switched by hand. `kBaseUrl` feeds Dio `BaseOptions`, `TokenRefreshService`, the get_it `'baseUrl'` string, `resolveMediaUrl` (also `lib/core/utils/media_url.dart`) and three tests. A commented-out line cannot be read at runtime, so both URLs must exist as constants for the label to be derived.
- The code does not say which URL is Live. PM answer (2026-12-03): `http://103.38.50.206:3061/` = **Dummy**, `http://maribell.mictco.com:3052/` = **Live**. The active URL today is the Dummy one.
- Drawer logo block: `admin_side_drawer.dart` lines 208-227 (`showLabels` expanded: `ImageConstants.newAdminIcon`, height 55; collapsed: 28 px `ImageConstants.logo` with tooltip), then `SizedBox(height: 35)`. The version label (`_AppVersionLabel`) is the existing small-text style in the drawer (`AppColors.textMuted`, `fontSize: 10.sp`, weight w400).

## Design
In `service_locator.dart`:
```dart
const String kLiveBaseUrl = 'http://maribell.mictco.com:3052/';
const String kDummyBaseUrl = 'http://103.38.50.206:3061/';
/// Active API base URL. Point at kLiveBaseUrl or kDummyBaseUrl.
const String kBaseUrl = kDummyBaseUrl;

String? environmentLabelFor(String baseUrl)   // 'Maribel Live' | 'Maribel Dummy' | null for any other URL
final String? kEnvironmentLabel = environmentLabelFor(kBaseUrl);
```
- `kBaseUrl` keeps its name, type and value, so every existing consumer is untouched. The one-line manual switch stays: change which constant `kBaseUrl` points to.
- The label is computed from `kBaseUrl` only; there is no second flag.
- Drawer: when labels are shown (expanded drawer), a small `Text(kEnvironmentLabel)` is placed directly under the logo, when `kEnvironmentLabel != null`. Style follows the existing `_AppVersionLabel` text (muted colour, small, Montserrat from the theme); no new colours or widgets. The collapsed (72 px) drawer shows no label (text does not fit); the logo tooltip is unchanged.

## Decisions
| # | Decision | Approved by |
|---|---|---|
| E1 | `103.38.50.206:3061` = Dummy, `maribell.mictco.com:3052` = Live | PM (2026-12-03) |
| E2 | Two named constants plus `kBaseUrl = <one of them>`; label derived by comparing `kBaseUrl` to them (no separate environment flag) | Team Head (Solution Architect check) |
| E3 | Collapsed drawer shows no label | Team Head |
| E4 | A text label specified in the PM's request is the design source; no new component, colour or asset | Team Head |
| E5 | `kBaseUrl` name, type, value and all consumers unchanged; no API, DI or Dio change | Team Head |
| E6 | `AdminSideDrawer` gets an optional `String? environmentLabel` parameter defaulting to `kEnvironmentLabel`, so the Live and null cases are testable without editing source. Call sites stay unchanged (default applies). `environmentLabelFor` ignores a trailing `/` and letter case on both sides, so a harmless URL edit does not silently drop the label | Team Head (QA + Architect) |
| E7 | A test asserts `environmentLabelFor(kBaseUrl) != null`, so a hand-typed URL matching neither constant fails `flutter test` instead of hiding the label | Team Head (Architect) |
| E8 | The old commented-out URL line is removed (it becomes `kLiveBaseUrl`); a one-line comment explains the switch. Label sits in the expanded-logo branch in one `Column` with the logo, same `horizontal: 6` padding, `SizedBox(height: 35)` kept; the nav list moves down by the label height (about 14 px), reported to the PM | Team Head (Architect) |

## Acceptance criteria
1. With `kBaseUrl = kDummyBaseUrl` the expanded drawer shows "Maribel Dummy" under the logo; with `kLiveBaseUrl` it shows "Maribel Live".
2. The label comes only from `kBaseUrl`; `environmentLabelFor` returns null for an unknown URL, and the drawer then shows no label.
3. Collapsed drawer unchanged. Nothing else in the drawer, and no API behaviour, changes.
4. Active URL value stays `http://103.38.50.206:3061/`.
5. `flutter analyze` adds no new issues; `flutter test` passes. Docs (`CONFIGURATION.md`, `modules/ADMIN_NAVIGATION.md`, `DECISIONS.md`) updated.
