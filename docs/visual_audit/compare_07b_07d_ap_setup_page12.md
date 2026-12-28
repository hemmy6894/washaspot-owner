# AP setup and saved result · PDF page 12

The approved PAGE 07B and inline STATE 07D panels and the running Flutter Web captures use a 393 × 844 viewport. The app used synthetic fixture data in this visual walkthrough; no production AP was registered.

| Panel | Side-by-side evidence |
| --- | --- |
| 07B Access point setup | [PDF and Flutter Web](current/07B_access_point_setup_comparison.png) |
| 07D Access point added | [PDF and Flutter Web](current/07D_access_point_added_comparison.png) |

Opening path: Sites → Mikocheni → Add router or access point → Access point → Continue. The form accepts a device label and device type. Save submits one idempotent request, then the inline saved state offers Check monitoring status → PAGE 07C and Back to location → PAGE 07. Cancel/Back from the untouched form returns to the device chooser. The full path, inline result, and return routes were clicked in the running Web preview after the fixes.

An uncertain save preserves its request key and original label/type. Repeating the same request is safe; editing details after an uncertain result blocks a second create and sends the owner back to the location to inspect its AP list. A definitive validation error permits correction with a fresh key. Fields, Back, Cancel, and bottom navigation stay blocked while a save is pending. The white support notice no longer has an icon, matching the approved panel.

The saved state reports registration only. The local API records compatibility UNKNOWN for MikroTik RouterOS or UNSUPPORTED for other devices; it does not report live health. The PDF's sample success wording and simulated OS bars are reference artwork. Web font rasterization and some spacing differ. No 99/100 score, physical AP monitoring, or deployed API verification is claimed. English/Kiswahili light/dark widget tests cover 07B and 07D. The saved side-by-side files predate the support-notice icon fix; a live browser visual check confirmed the revised screen, but updated comparison files and Web captures for the other three variants remain pending.

Checks: Flutter analysis passed; all 154 Flutter tests passed, including 14 focused page 12–13 tests. The focused Laravel AP inventory, permission, and idempotency test passed with 27 assertions. The `/owner/` Flutter Web build passed locally; it was not deployed.
