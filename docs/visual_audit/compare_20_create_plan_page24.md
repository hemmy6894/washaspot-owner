# Page 24/47: Create a plan and publish states

Source: [one-workflow handoff PDF](../../output/pdf/WashaSpot_Owner_One_Page_One_Workflow_Handoff.pdf), page 24. The approved English/light panels were cropped to 393 × 844 beside Flutter captures at 393 × 844, using 24-hour Wi-Fi, Mikocheni, and TZS 3,000. The PDF includes simulated OS status and gesture bars; the Web and widget captures contain only the Flutter viewport.

| ID | Approved PDF | Flutter capture |
| --- | --- | --- |
| 20 Create a plan | ![PDF 20](reference/page24_20_en_light.png) | ![Flutter 20](current/page24_20_en_light.png) |
| 20A Review before publishing | ![PDF 20A](reference/page24_20A_en_light.png) | ![Flutter 20A](current/page24_20A_en_light.png) |
| 20B Publish result | ![PDF 20B](reference/page24_20B_en_light.png) | ![Flutter 20B](current/page24_20B_en_light.png) |

Other captures: [20 EN dark](current/page24_20_en_dark.png), [20 SW light](current/page24_20_sw_light.png), [20 SW dark](current/page24_20_sw_dark.png), [20A EN dark](current/page24_20A_en_dark.png), [20A SW light](current/page24_20A_sw_light.png), [20A SW dark](current/page24_20A_sw_dark.png), [20B EN dark](current/page24_20B_en_dark.png), [20B SW light](current/page24_20B_sw_light.png), [20B SW dark](current/page24_20B_sw_dark.png). The PDF gives no approved SW or dark panels on page 24, so those use the shared tokens and localization.

The running Flutter Web fixture was opened at 393 × 844 through Home → Plans → Create a plan. Its form, review, and published states, Back to edit, View Wi-Fi plan, app-bar Back, and Back to plans were visibly checked. The created plan appeared in the refreshed Plans list. Web snapshots were inspected; the linked reproducible PNGs were generated from Flutter widget rendering. The Web fixture does not issue a production plan.

PAGE 20 is `lib/features/plans/pages/create_wifi_plan_page.dart`. It reads owner-scoped `GET /api/v1/owner/sites`, then sends one `POST /api/v1/owner/plans` only after review. STATE 20A and 20B are local states in that page. On a failed or uncertain POST, retry retains its `Idempotency-Key`, including after Back to edit with unchanged values. Edited values receive a new key. The local Laravel create endpoint stores the response for the same owner/key/body, returns the same plan on retry, and rejects a changed body with 409. A missing or mismatched response cannot trigger 20B. View Wi-Fi plan uses the returned ID for `GET /api/v1/owner/plans/{planId}`.

The PDF form shows the channels text as a summary; the current contract has no per-plan channel selection. Flutter presents the supported voucher/online combination without offering a nonfunctional channel toggle. It also has no bandwidth profile picker on this form; the published detail reports that the profile is unassigned until configured. The current controls, vertical spacing, colors, and content order are close to the PDF. Browser font rasterization and icons differ, and the footer/subtitle wording can vary by localization. A 99/100 visual score is not claimed.

Local checks: `test/create_plan_page24_test.dart` passed failure/retry/key reuse, changed-payload key rotation, denied/empty sites, published-ID navigation, and invalid-response tests; `tool/page24_visual_capture_test.dart` passed all four EN/SW light/dark capture runs. The full Flutter suite passed 183 tests. `flutter analyze`, the `/owner/` release Web build, `PlanOwnerApiTest` (3 tests/43 assertions), and OpenAPI JSON parsing passed. Deployment and an authenticated production POST are pending; no live plan was created for this audit.
