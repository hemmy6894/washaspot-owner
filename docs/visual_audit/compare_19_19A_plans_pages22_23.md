# Pages 22–23/47: Wi-Fi plans and published plan detail

Source: [one-workflow handoff PDF](../../output/pdf/WashaSpot_Owner_One_Page_One_Workflow_Handoff.pdf), pages 22–23. English/light PDF phone panels are beside 393 × 844 Flutter fixture captures using the same two plan names, site, bandwidth label, and validity.

| ID | Approved PDF panel | Flutter fixture capture |
| --- | --- | --- |
| 19 Customer Wi-Fi plans | ![PDF 19](reference/page22_19_en_light.png) | ![Flutter 19](current/page22_19_en_light.png) |
| 19A Published plan detail | ![PDF 19A](reference/page23_19A_en_light.png) | ![Flutter 19A](current/page23_19A_en_light.png) |

Other captures: [19 English dark](current/page22_19_en_dark.png), [19 Kiswahili light](current/page22_19_sw_light.png), [19 Kiswahili dark](current/page22_19_sw_dark.png), [19A English dark](current/page23_19A_en_dark.png), [19A Kiswahili light](current/page23_19A_sw_light.png), [19A Kiswahili dark](current/page23_19A_sw_dark.png). The PDF supplies English/light samples for these pages. Its OS status and gesture chrome are absent from Flutter Web, and icon shape/font rasterization differ. A 99/100 score is not claimed.

The running Flutter Web fixture was inspected at 393 × 844 through Home → Plans → 12-hour pass → Back to Wi-Fi plans. Create a plan and Manage bandwidth profiles each opened their expected routes; no publish action was triggered. Browser screenshots were inspected but not exported. The saved Flutter images are reproducible widget-rendered captures from `tool/page22_23_visual_capture_test.dart`.

PAGE 19 lives in `lib/features/plans/pages/wifi_plans_page.dart`, owned by the Plans tab. It reads all pages of owner-scoped `GET /api/v1/owner/plans`, displays grouped rows, and keeps the approved fixed actions. Voucher batches remain reachable from Dashboard → Create vouchers. PAGE 19A lives in `lib/features/plans/pages/wifi_plan_detail_page.dart`; its plan row opens a route that calls `GET /api/v1/owner/plans/{planId}`. Detail uses actual plan data and does not substitute a raw ID for a missing site/profile name. Loading, empty, denied, retry, and Back paths are represented; no plan write occurs in either page.

**Contract gap:** The locally changed Laravel Plan payload adds nullable `site_name` and `bandwidth_profile_name`, owner-checked and covered by the OpenAPI Plan schema. This is not deployed or live verified. The backend does not store a per-plan voucher-only setting. The PDF's first plan uses voucher-only fixture presentation, while real enabled plans are presented as voucher or online payment because both current flows can address them. A configurable voucher-only mode needs an explicit backend field and enforcement in guest purchase and voucher operations; the UI does not invent that setting for live plans. The fixture-only detail title adds “Wi-Fi” to match the PDF; live detail titles use the exact API plan name.

Local checks: `test/plans_pages22_23_test.dart` passed nine tests for EN/SW light/dark, both Back controls, pagination, denied/empty/retry, a legacy response, and 320 × 568 Kiswahili layout. `tool/page22_23_visual_capture_test.dart` passed four captures. The existing 32-test widget suite passed after updating the voucher opening path. Laravel `PlanOwnerApiTest` passed 2 tests / 36 assertions locally; `flutter analyze`, OpenAPI JSON parsing, and the `/owner/` release Web build passed. Production owner reads, live payments, voucher issuance, and the 99/100 visual target remain unverified.
