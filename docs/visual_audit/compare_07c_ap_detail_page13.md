# Access point detail · PDF page 13

[Side-by-side PDF and running Flutter Web at 393 × 844](current/07C_access_point_detail_comparison.png)

Additional saved Web views: [English dark](current/07C_access_point_detail_dark_en.jpg), [Kiswahili light](current/07C_access_point_detail_light_sw.jpg), and [Kiswahili dark](current/07C_access_point_detail_dark_sw.jpg). The dark Back link now uses the shared accent token and is visible in both dark captures.

The Web preview opened Sites → Mikocheni → Lobby access point, then Back to site. It also opened 07C from inline 07D and confirmed that the explicit Back to site action reaches the location, while the app-bar Back returns to 07D. The saved AP detail uses `GET /api/v1/owner/sites/{siteId}/aps/{apId}` for an API-backed owner. The subtitle and notice now use that fresh result instead of stale list status. An unknown status stays unknown; ONLINE requires a last-seen timestamp before showing normal reporting. A read failure shows the API error and Retry. Neither status creates a seven-day percentage. View event history opens PAGE 18A, whose local API still returns `NETWORK_TELEMETRY_UNAVAILABLE` without historical measurements.

The reference has a sample 99.2% uptime and 98.6% probe coverage. The backend supplies neither metric, so the running page says an estimate will appear when compatible telemetry arrives. The notice now uses the approved vertical accent bar. The reference includes simulated OS chrome absent from Flutter Web. These are material data differences; no 99/100 or production visual sign-off is claimed. The saved English/Kiswahili light/dark Web captures predate the fresh-status and accent-bar fix; English light was rechecked live after the fix, but updated files for all four variants remain pending.

Checks: Flutter analysis passed; all 154 Flutter tests passed. The focused page 12–13 tests cover stale versus fresh API status, permission denial with Retry, Back routes, and EN/SW light/dark rendering. The focused Laravel AP test passed with 27 assertions. The `/owner/` Flutter Web build passed locally; it was not deployed.
