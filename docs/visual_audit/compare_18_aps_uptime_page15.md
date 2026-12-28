# Page 15/47: PAGE 18, APs and uptime

Source: `output/pdf/WashaSpot_Owner_One_Page_One_Workflow_Handoff.pdf`, page 15 (PAGE 18 in the original handoff). The PDF panel and the local Flutter Web preview were captured at 393 × 844 with Mikocheni, Lobby access point, and Office access point. This is a synthetic visual fixture, not a production telemetry claim.

| Evidence | Capture |
| --- | --- |
| Approved light English panel beside current Web | [Side-by-side comparison](current/18_aps_uptime_comparison.png) |
| Fixture, light English | [Screen](current/18_aps_uptime_fixture_light_en.png) |
| Fixture, dark English | [Screen](current/18_aps_uptime_fixture_dark_en.png) |
| Fixture, light Kiswahili | [Screen](current/18_aps_uptime_fixture_light_sw.png) |
| Fixture, dark Kiswahili | [Screen](current/18_aps_uptime_fixture_dark_sw.png) |
| Telemetry unavailable, EN/SW in both themes | [EN light](current/18_aps_uptime_unavailable_light_en.png), [EN dark](current/18_aps_uptime_unavailable_dark_en.png), [SW light](current/18_aps_uptime_unavailable_light_sw.png), [SW dark](current/18_aps_uptime_unavailable_dark_sw.png) |
| Permission denied and empty AP inventory | [Denied](current/18_aps_uptime_denied_light_en.png), [Empty](current/18_aps_uptime_empty_light_en.png) |

**Opening path:** Sites tab → selected location → View site uptime. The route is a `MaterialPageRoute` from `lib/features/sites/pages/site_detail_page.dart` to `lib/features/sites/pages/access_point_uptime_page.dart`. Back returns to the location. An AP row opens `access_point_detail_page.dart` with the selected AP identity; Back returns to PAGE 18. “Change date range” opens a local 7/30-day sheet and re-reads the API. “View event history” opens PAGE 18A with the selected range; Back returns to PAGE 18. These interactions were exercised in the running Flutter Web preview and covered by widget tests.

**Current data path:** `GET /api/v1/owner/sites/{siteId}/aps` now reads saved owner-scoped AP records locally; `GET /api/v1/owner/sites/{siteId}/uptime?from=…&to=…` reads the selected range but still returns HTTP 503 `NETWORK_TELEMETRY_UNAVAILABLE`. Loading, empty, permission denied, failed/unavailable, and retry states are separate. A failed uptime read leaves the saved AP inventory visible. Production authenticated behavior has not been checked. Fixture APs and measurements appear only in the dedicated visual preview target.

**Visual review:** The page now follows the PDF's header, site/range line, filter pills, compact AP rows, metric card, footer action order, and Sites tab. The PDF shows “Observed uptime · 99.2%” and “Probe coverage 98.6%”; the API contract defines neither a percentage metric nor probe coverage. The live app therefore shows the returned measurement count only. On the current backend it shows the unavailable notice instead of the fixture list. The PDF includes OS status and gesture bars that Flutter Web does not render. Text rasterization and a few pixel positions differ. No 99/100 score or production visual sign-off is claimed.

**Local checks at the page 15 checkpoint:** `flutter analyze --no-pub` found no issues; the full `flutter test --no-pub` suite passed 103 tests; `flutter build web --no-pub` succeeded. Later AP inventory implementation adds a widget test for visible saved APs during uptime failure and Laravel tenant/idempotency tests; see the latest checklist results. The widget tests cover EN/SW, light/dark, selected AP, date range through event history, loading, empty, denied, unavailable, and retry. Physical AP telemetry and the production owner session are pending.
