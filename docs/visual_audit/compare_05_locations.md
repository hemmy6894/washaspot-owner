# Page 9/47 · 05 Locations

The approved PAGE 05 panel is rendered from the one-page handoff PDF. The reference panel and running Flutter Web capture are both 393 × 844. The Web app opened through the Sites tab using synthetic fixture data; it did not call or change production.

| Approved PDF | Running Flutter Web |
| --- | --- |
| ![PDF Locations](reference/05_locations_light_phone.png) | ![Flutter Locations](current/05_locations_light_phone.jpg) |

[Side-by-side phone comparison after AP registration](current/05_locations_ap_comparison.png)

The running view has the approved Locations title, subtitle, two location cards, status filter, Add location action, and selected Sites tab. The location cards open Site details before any router detail. Back returns to Locations and reloads counts. The filter shows Sinza alone in Needs attention, and Add location opens PAGE 06 and returns with Back.

Each card uses API count fields. The local Laravel `GET /api/v1/owner/sites` returns owner-scoped registered router and AP counts, stored ONLINE router count, and active, unexpired stored guest-session count for every paginated location. Flutter follows all pages and omits the AP phrase for a saved zero. `POST /sites/{siteId}/aps` now registers an AP idempotently; the count means **registered**, not monitored. Live AP health and guest-session ingestion are absent, so neither an AP inventory count nor a stored session zero certifies live connectivity.

Additional running captures: [English dark](current/05_locations_dark_phone.jpg), [Kiswahili light](current/05_locations_sw_light_phone.jpg), and [Kiswahili dark](current/05_locations_sw_dark_phone.jpg). The selected dark tab uses the shared accent token. The filter chip contrast was corrected for dark mode. Widget tests cover the page in both languages and themes, plus empty and permission-denied states; repository tests cover two-page loading and unknown counts.

The current Web fixture walkthrough confirmed Sites → Mikocheni → Add device → Access point → Save → AP detail → Back to location. The local backend AP inventory test passed with tenant, role, idempotency, count, and detail checks. The updated migration and endpoints have not been deployed or tested against a production owner. The final local gates passed: Laravel 86 tests / 1,004 assertions, Flutter 124 tests, Flutter analyze, Flutter Web build for `/owner/`, Pint, and OpenAPI JSON/reference checks.

The PDF includes simulated OS status and gesture bars, which Flutter Web does not render. The PDF says “monitored AP”; the app says “registered AP” because health telemetry is not available. Live AP telemetry, live session ingestion, deployed API fields, and Android remain unverified. **No 99/100 visual score is assigned.**
