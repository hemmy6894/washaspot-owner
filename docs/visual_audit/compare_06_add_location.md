# Page 10/47 · 06 Add a location

Source: approved handoff PDF, page 7, copied into the one-page workflow PDF as page 10/47. The reference phone crop is 391 × 844 and the running Flutter Web capture is a 393 × 844 viewport. Both use blank form fixture data, English, light theme.

| PDF reference | Running Flutter Web |
| --- | --- |
| ![PDF Add location](reference/06_add_location_light_phone.png) | ![Flutter Add location](current/06_add_location_light_en_latest.jpg) |

[Current side-by-side comparison](current/06_add_location_light_comparison_latest.png). Other current running captures: [dark English](current/06_add_location_dark_en_latest.jpg), [light Kiswahili](current/06_add_location_light_sw_latest.jpg), [dark Kiswahili](current/06_add_location_dark_sw_latest.jpg). The PDF has no Kiswahili or dark version of this page; these use the shared theme and translations.

## Checked locally

- Opened through Home → Sites → Add location in Flutter Web; Back and Cancel return to Locations and refresh the list. The selected Sites tab is visible. The first-time Dashboard path switches to Locations after a confirmed save. The production Web form was also opened read-only and returned to Dashboard; it displays the Guest Wi-Fi name field. No production create was submitted.
- Name, time zone, Guest Wi-Fi name, Save location, and Cancel match the approved page. The header divider was restored; dark Cancel now reads the shared Accent token. Empty-name and empty Guest Wi-Fi name validation were exercised in Web. The name and time zone controls and Cancel/Back were checked. A 320 × 568 phone with a 260-pixel keyboard inset keeps Save reachable without a layout overflow.
- While a POST is pending, name, time zone, Guest Wi-Fi name, Save, Cancel, Back, and bottom navigation are disabled. An uncertain failure retains the request key and original details for a safe retry. Editing those details after an uncertain failure blocks a second POST and directs the owner to inspect Locations. A definitive 422 validation failure can use a fresh key after correction. Focused widget tests cover these paths.
- Local Laravel create/list/detail echo the Wi-Fi name. Repeating the same keyed create returns the same site; changing the payload for that key returns 409. This was tested against the local test database only.
- Guest Wi-Fi name is a saved label, not a router or wireless AP configuration. PAGE 06 does not claim that a guest network is broadcasting.

## Tests and build

- `flutter analyze --no-pub`: no issues.
- Focused Page 06 tests after the pending-save Back guard: 4 passed, 0 failed. Final full Flutter suite: 139 passed, 0 failed.
- Laravel focused location persistence and tenant tests: 2 passed, 19 assertions.
- `flutter build web --no-pub --base-href /owner/ --no-wasm-dry-run` passed after the final guard. The `/owner/` ZIP in `build/washaspot-owner-web.zip` was rebuilt locally; it has not been deployed.

## Remaining differences and checks

- Flutter Web does not draw the phone OS status bar or gesture indicator shown in the PDF. Compare those on Android separately; no app styling was changed to imitate browser chrome.
- Form typography and spacing are close but not pixel-identical to the static reference. The reference crop is two pixels narrower than the Web viewport. The 99/100 target is a review goal, not a claimed score.
- The deployed **UI** shows Guest Wi-Fi name; the deployed migration and API echo are not verified because no live site was created. If an older API drops the value after creating a site, Flutter shows a warning and prevents a second POST from the form.
