# Page 11/47 · 07 Site details and 07A Device type chooser

Source: approved Page/State Handoff PDF, original page 7, reproduced as page 11/47. Both reference phones and running Flutter Web captures are 393 × 844 with the Mikocheni fixture, English, light theme.

| PDF Site details | Running Flutter Web |
| --- | --- |
| ![PDF site](reference/07_site_details_light_phone.png) | ![Flutter site](current/07_site_details_light_en.png) |

[Site details side-by-side](current/07_site_details_light_comparison.png)

| PDF 07A chooser | Running Flutter Web |
| --- | --- |
| ![PDF chooser](reference/07A_device_chooser_light_phone.png) | ![Flutter chooser](current/07A_device_chooser_light_en.png) |

[Chooser side-by-side](current/07A_device_chooser_light_comparison.png)

Additional running captures: [site dark EN](current/07_site_details_dark_en.png), [chooser dark EN](current/07A_device_chooser_dark_en.png), [site light SW](current/07_site_details_light_sw.png), [chooser light SW](current/07A_device_chooser_light_sw.png), [site dark SW](current/07_site_details_dark_sw.png), [chooser dark SW](current/07A_device_chooser_dark_sw.png). The handoff has no dark or Kiswahili versions of this page; these use the shared tokens and translations.

## Checked locally

- Opened through Home → Sites → Mikocheni. Back returns to Locations. The selected Sites tab remains visible. Router cards open their stored owner-scoped IDs; View site uptime opens page 18.
- Add router or access point opens 07A as an inline state on Site details, without a new route. Cancel and Back return to 07. Selecting MikroTik router or Access point then Continue opens the corresponding setup page. The AP setup route remains gated because AP registration is unavailable.
- API-backed Site details uses `GET /api/v1/owner/sites/{siteId}` for the current site name, router IDs and names, models, saved reachability, guest readiness, last-report timestamps, and counts. Router models are parsed without adding a field absent from the PDF layout. Unknown or unavailable AP data is shown explicitly, not as zero or a fixture AP. Loading, permission denied/error with retry, and empty inventory have local widget coverage. Laravel verifies owner scoping and excludes a misassigned router belonging to another owner. A 320 × 568 widget check passes in both languages and themes.

## Final checks

- `flutter analyze --no-pub`: no issues.
- `flutter test --no-pub -r compact`: 90 passed.
- `php artisan test`: 83 passed, 940 assertions.
- OpenAPI JSON parse: passed.
- `flutter build web --release --base-href /owner/`: passed.

## Differences and remaining checks

- Flutter Web does not draw the OS status bar or gesture indicator in the PDF. Android visual review is still pending. The current header/card typography and divider are closer to the reference but have not been scored at 99/100.
- The PDF fixture shows a Lobby access point; the live API has no AP inventory source and returns `ap_count: null`. That card appears only in the visual fixture. No live AP status has been inferred.
- `last_seen_at` is a saved report timestamp, not proof of current online status. The API-backed card avoids an “Online” claim based only on private reachability.
- The production API and real owner data were not read or changed in this page audit. Deployed response shape and Android behavior remain unverified.
