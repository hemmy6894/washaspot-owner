# WashaSpot Owner handoff audit

Source: `WashaSpot_Owner_App_Full_Flow_Page_State_Handoff.pdf` (29 design sheets, 105 labeled screens/states). This audit treats `24B`, `24E`, and `26` as optional/deferred and outside launch scope. That leaves **45 launch PAGE IDs and 57 launch STATE/INLINE STATE IDs (102 IDs total)**.

## Audit status

- All 45 launch PAGE IDs have an individual `*_page.dart` file and a source-traced path from the owner UI. The app uses `Navigator.push(MaterialPageRoute)` rather than named routes; the route column below records that runtime stack path.
- IDs 18 and 18A were missing from the first audit. Both pages are now implemented and reachable from Site details / Access point details.
- `router_setup_page.dart` represented state UI for PAGE 08. It was removed; its handoff and verification states now stay on Connect a router as required by the PDF labels.
- The owner can switch English/Kiswahili in the app settings. The English and Kiswahili string tables have matching keys. Dashboard layout is widget-tested in both themes and languages.
- Flutter Web renders the sign-in page in the in-app phone preview. The browser click API focuses controls without activating them; the extension screenshot action reports a recording error. Therefore PAGE 01 is the only live visual inspected, and the remaining page/state visual comparisons are **not verified**. Widget tests are not counted as screenshot comparisons.
- No 99/100 visual score is claimed. Android verification and live API integration remain pending.

## Launch PAGE inventory

`MaterialPageRoute` in the route column means an in-app Navigator push. Main tab pages are reachable from the bottom navigation. These are route paths as implemented, not named URL routes.

| ID | PDF PAGE | Dart file | Runtime route | Owner opening path | Source / test status |
| --- | --- | --- | --- | --- | --- |
| 01 | Owner sign-in | `lib/features/auth/pages/sign_in_page.dart` | App root while signed out | Open app / sign out | Route and email-code branch widget-tested; live sign-in screenshot captured |
| 02 | Create your business | `lib/features/auth/pages/create_business_page.dart` | MaterialPageRoute from 01 | Sign in → Create a business account | Widget-tested |
| 04 | Dashboard | `lib/features/dashboard/pages/dashboard_page.dart` | DashboardShell after valid code | Sign in → verify code → Home | Widget-tested in EN/SW and both themes |
| 01B | Request password reset | `lib/features/auth/pages/request_password_reset_page.dart` | MaterialPageRoute from 01 | Sign in → Forgot password | Widget-tested |
| 01C | Reset password | `lib/features/auth/pages/reset_password_page.dart` | MaterialPageRoute from 01E preview link | Forgot password → Send reset link → Open reset link · Preview | Widget-tested |
| 03 | Your SaaS subscription | `lib/features/subscription/pages/subscription_page.dart` | MaterialPageRoute from 27A; expired Dashboard CTA | More → Business settings → Subscription and invoices, or Renew subscription | Widget-tested |
| 03C | Owner invoices | `lib/features/subscription/pages/invoices_page.dart` | MaterialPageRoute from 03 | Subscription → View invoices | Widget-tested |
| 03D | Owner invoice detail | `lib/features/subscription/pages/invoice_detail_page.dart` | MaterialPageRoute from 03C | Invoices → select WS-025 | Widget-tested |
| 05 | Locations | `lib/features/sites/pages/sites_page.dart` | Sites tab | Bottom navigation → Sites | Route traced; site setup flow widget-tested |
| 06 | Add a location | `lib/features/sites/pages/add_location_page.dart` | MaterialPageRoute from 05 | Sites → Add location | Widget-tested |
| 07 | Site details | `lib/features/sites/pages/site_detail_page.dart` | MaterialPageRoute from 05 | Sites → select Mikocheni or Sinza | Route traced; device setup flow widget-tested |
| 08 | Connect a router | `lib/features/sites/pages/connect_router_page.dart` | MaterialPageRoute from 07 | Site details → Add router or access point → MikroTik router | Widget-tested through verified result |
| 07B | Access point setup | `lib/features/sites/pages/access_point_setup_page.dart` | MaterialPageRoute from 07 | Site details → Add router or access point → Access point | Widget-tested |
| 07C | Access point detail | `lib/features/sites/pages/access_point_detail_page.dart` | MaterialPageRoute from 07 or 07B result | Site details → Lobby access point; or save AP → Check monitoring status | Route traced; setup result widget-tested |
| 18 | APs and uptime | `lib/features/sites/pages/access_point_uptime_page.dart` | MaterialPageRoute from 07 | Site details → View site uptime | Added in this audit; widget-tested |
| 18A | Uptime event history | `lib/features/sites/pages/uptime_event_history_page.dart` | MaterialPageRoute from 18 or 07C | APs and uptime → View event history; or AP details → View event history | Added in this audit; widget-tested |
| 10 | Router details | `lib/features/routers/pages/router_detail_page.dart` | MaterialPageRoute from 07 or 04 | Site router row, Dashboard router metric, or attention card | Route traced; router flow widget-tested |
| 34 | Active customers | `lib/features/routers/pages/active_customers_page.dart` | MaterialPageRoute from 10 | Router details → View connected users | Widget-tested with read-only session detail |
| 11 | Router controls | `lib/features/routers/pages/router_controls_page.dart` | MaterialPageRoute from 10 | Router details → Open router controls | Widget-tested |
| 17A | Router action history | `lib/features/routers/pages/router_action_history_page.dart` | MaterialPageRoute from shutdown request state | Router controls → Review reboot or shutdown → Shut down RouterOS → Verify shutdown access → Open action history | Widget-tested with shutdown staging flow |
| 17B | Router action detail | `lib/features/routers/pages/router_action_detail_page.dart` | MaterialPageRoute from 17A | Action history → select request DEMO-ACT-043 or 044 | Widget-tested |
| 19 | Customer Wi-Fi plans | `lib/features/plans/pages/wifi_plans_page.dart` | Plans tab | Bottom navigation → Plans | Route traced; plan/voucher flows widget-tested |
| 19A | Published plan detail | `lib/features/plans/pages/wifi_plan_detail_page.dart` | MaterialPageRoute from 19 | Plans → select a published pass | Widget-tested |
| 20 | Create a plan | `lib/features/plans/pages/create_wifi_plan_page.dart` | MaterialPageRoute from 19 | Plans → Create a plan | Widget-tested through review/publish |
| 21 | Bandwidth profile | `lib/features/plans/pages/bandwidth_profile_page.dart` | MaterialPageRoute from 19 | Plans → Manage bandwidth profiles | Widget-tested |
| 22 | Voucher batches | `lib/features/plans/pages/voucher_batches_page.dart` | MaterialPageRoute from 19 | Plans → Voucher batches | Widget-tested |
| 22C | Existing batch detail | `lib/features/plans/pages/voucher_batch_detail_page.dart` | MaterialPageRoute from 22 | Voucher batches → Open existing batch | Widget-tested with preview/print/revoke states |
| 23 | Sales and payments | `lib/features/sales/pages/sales_page.dart` | Sales tab | Bottom navigation → Sales | Route traced; sales/report/agent flow widget-tested |
| 23A | Guest payment list | `lib/features/sales/pages/guest_payment_activity_page.dart` | MaterialPageRoute from 23 | Sales → Guest payment activity | Widget-tested |
| 23B | Payment detail and verification | `lib/features/sales/pages/payment_detail_page.dart` | MaterialPageRoute from 23A | Guest payment activity → select Order 104 or 105 | Widget-tested |
| 24 | Reports and exports | `lib/features/sales/pages/reports_page.dart` | MaterialPageRoute from 23 | Sales → Reports and exports | Widget-tested |
| 25 | Resellers and agents | `lib/features/sales/pages/agents_page.dart` | MaterialPageRoute from 23 | Sales → Manage assignments and agent access | Widget-tested |
| 25A | Agent invitation | `lib/features/sales/pages/invite_agent_page.dart` | MaterialPageRoute from 25 | Resellers and agents → Invite reseller or agent | Widget-tested |
| 25B | Agent details and assignments | `lib/features/sales/pages/agent_detail_page.dart` | MaterialPageRoute from 25 | Resellers and agents → Agent 01 | Widget-tested with assignment/suspension sheets |
| 27 | More owner settings | `lib/features/settings/pages/owner_settings_page.dart` | More tab | Bottom navigation → More | Route traced; owner settings flow widget-tested |
| 27A | Business settings | `lib/features/settings/pages/business_settings_page.dart` | MaterialPageRoute from 27 | More → Open business settings | Widget-tested |
| 28 | Roles and permissions | `lib/features/settings/pages/roles_permissions_page.dart` | MaterialPageRoute from 27 or 27A | More → People and controls / Business settings → People and permissions | Widget-tested |
| 29 | Audit and activity | `lib/features/settings/pages/audit_activity_page.dart` | MaterialPageRoute from 27A | Business settings → Audit and activity | Widget-tested |
| 29A | Audit event detail | `lib/features/settings/pages/audit_event_detail_page.dart` | MaterialPageRoute from 29 | Audit and activity → select an event | Widget-tested |
| 30 | SMS and email templates | `lib/features/settings/pages/message_templates_page.dart` | MaterialPageRoute from 27A | Business settings → Message templates | Widget-tested |
| 30A | Template draft editor | `lib/features/settings/pages/template_editor_page.dart` | MaterialPageRoute from 30 | Message templates → Edit template | Widget-tested |
| 30C | Published template versions | `lib/features/settings/pages/template_versions_page.dart` | MaterialPageRoute from 30 or 30A | Message templates / editor → View published versions | Widget-tested |
| 31 | Integrations and API | `lib/features/settings/pages/integrations_page.dart` | MaterialPageRoute from 27A | Business settings → Integrations and API | Widget-tested |
| 31A | Integration scopes and logs | `lib/features/settings/pages/integration_scopes_page.dart` | MaterialPageRoute from 31 | Integrations and API → Reporting client | Widget-tested |
| 32 | Business branding | `lib/features/settings/pages/business_branding_page.dart` | MaterialPageRoute from 27A | Business settings → Business branding | Widget-tested |

## Launch STATE and INLINE STATE inventory

Each state remains on the parent page or in its local sheet. “Widget-tested” means the state is exercised by one of the workflow tests; it does not imply the state has an individual Web screenshot comparison.

| ID | Parent PAGE | State from the PDF | Trigger in the owner UI | Status |
| --- | --- | --- | --- | --- |
| 01A | 01 | Email sign-in code | Submit valid password on Sign in | Widget-tested |
| 01E | 01B | Reset link sent / check inbox | Send reset link | Widget-tested |
| 01D | 01C | Password updated result | Save matching new passwords | Widget-tested |
| 03A | 03 | Renewal sheet | Subscription → Renew subscription | Widget-tested |
| 03B | 03 | Subscription review | Open subscription and review active plan/limits | Widget-tested |
| 03E | 03A | Renewal pending | Request mobile-money payment; pending is initial result | Widget-tested |
| 03F | 03A | Renewal failed | Payment sheet → Show failed | Widget-tested |
| 03G | 03A | Renewal confirmed | Payment sheet → Show confirmed | Widget-tested |
| 04A | 04 | Expired Dashboard | Subscription fixture reports expired access | Widget-tested |
| 04B | 04 | Connected sessions expanded | Tap the connected-sessions metric | Implemented; visual state not individually verified |
| 04C | 04 | Confirmed sales expanded | Tap the sales metric | Implemented; visual state not individually verified |
| 07A | 07 | Device type chooser sheet | Tap Add router or access point | Widget-tested |
| 07D | 07B | AP connection result / monitoring unavailable | Save AP setup | Widget-tested |
| 08A | 08 | Private connection notice | Open Connect a router | Widget-tested |
| 08B | 08 | Authorized installer handoff | Register and continue | Widget-tested |
| 09 | 08 | Verify router setup | Continue to authorized setup | Widget-tested |
| 09B | 08 | Setup test running | Start private setup test | Widget-tested |
| 09A | 08 | Test results and retry | Refresh setup check once | Widget-tested |
| 33 | 08 | Router setup verified | Refresh setup check after results | Widget-tested |
| 34A | 34 | Session detail sheet | Select an active guest session | Widget-tested |
| 12 | 11 | Pause guest Wi-Fi review | Router controls → Pause guest Wi-Fi | Widget-tested |
| 13 | 11 | Pause requested / awaiting verification | Confirm pause review | Widget-tested |
| 14 | 10 | Guest Wi-Fi paused | Check status after pause request | Widget-tested |
| 35 | 11 | Resume guest Wi-Fi review | Router controls → Resume guest Wi-Fi | Implemented; visual state not individually verified |
| 35A | 11 | Resume progress | Confirm resume | Implemented; visual state not individually verified |
| 15 | 11 | Reboot router review | Router controls → Reboot router | Widget-tested |
| 15A | 11 | Reboot requested | Authorize reboot | Widget-tested |
| 15B | 10 | Router back online | Check status after reboot | Implemented; visual state not individually verified |
| 16 | 11 | Shutdown staging review | Router controls → Shut down RouterOS | Widget-tested |
| 16A | 16 | Shutdown authorization | Verify identity and authorize | Widget-tested |
| 16B | 16 | Shutdown request status | Submit staging review | Widget-tested |
| 17 | 10 | Router unreachable | Router detail has stale/no contact | Implemented; visual state not individually verified |
| 36 | 11 | Action not verified | Open DEMO-ACT-044 in action history → Check status only; the local fixture confirms it remains unverified and says not to resend | Widget-tested |
| 20A | 20 | Review before publishing | Create a plan → Preview and publish | Widget-tested |
| 20B | 20 | Plan published result | Review Wi-Fi plan → Publish plan | Widget-tested |
| 21A | 21 | Bandwidth impact review | Review deployment | Widget-tested |
| 21B | 21 | Bandwidth status and history | Confirm deployment / check status | Widget-tested |
| 22A | 22 | Voucher QR preview | Review and generate a batch | Widget-tested |
| 22F | 22 | Voucher batch pending | In preview → Show pending result | Widget-tested |
| 22G | 22 | Voucher batch failed | In preview → Show failed result | Widget-tested |
| 22E | 22 | Voucher generation result | Generate batch successfully | Widget-tested |
| 22B | 22C | Print and export vouchers | Open batch → Print or export | Widget-tested |
| 22D | 22C | Revoke unused codes review | Open batch → Review revocation | Widget-tested |
| 24C | 24 | Report processing | Generate report | Widget-tested |
| 24A | 24 | Report export result | Processing → Check export status / ready result | Widget-tested |
| 24D | 24 | Report export failed | Processing → Show failed result | Widget-tested |
| 25D | 25A | Invitation sent result | Send invitation | Widget-tested |
| 25E | 25B | Agent assignment editor | Agent details → Review assignments | Widget-tested |
| 25C | 25B | Agent suspension review | Agent details → Review suspension | Widget-tested |
| 28A | 28 | Review combined roles | Change staff roles → Review changes | Widget-tested |
| 28B | 28 | Roles updated result | Confirm roles | Widget-tested |
| 30B | 30A | Template preview and publish | Edit template → Preview with test data | Widget-tested |
| 30D | 30A | Publish template confirmation | Preview → Review and publish version | Widget-tested |
| 32C | 32 | Branding editor | Business branding → Edit brand assets | Widget-tested |
| 32A | 32 | Guest branding preview | Save and preview | Widget-tested |
| 32B | 32 | Publish branding confirmation | Review branding changes | Widget-tested |
| 32D | 32 | Branding published | Publish branding | Widget-tested |

## Deferred reference IDs

| ID | PDF label | Launch treatment |
| --- | --- | --- |
| 24B | Scheduled reports (optional) | Deferred; no launch route or page file |
| 24E | Schedule editor (optional) | Deferred; no launch route or page file |
| 26 | Agent commissions (deferred reference) | Deferred; no launch route or page file |

## Visual comparison record

| Capture | PDF/PNG target | Running app capture | Result |
| --- | --- | --- | --- |
| Sign-in / ID 01 | PDF page 2, `01 · Owner sign-in` | In-app phone preview at `/`, fixture `owner@example.test` | Live preview inspected. Brand header, fields, and lower action group align broadly; the phone preview status strip stays blue while the PDF uses the app's neutral light surface. Not scored against 99/100. |
| Other 44 launch PAGEs and 57 launch states | Corresponding labeled screen in PDF pages 2–28; supplied dark sample for dashboard/router/renewal | Not captured in the Web preview | Pending: the preview click API only focuses controls and the extension screenshot command reports a recording error. |
| English and Kiswahili / both themes | Shared palette table and PDF dark samples | Widget layout checks for Dashboard only | Content key parity checked; Dashboard phone-width layout is exercised in both themes and languages. Full per-page visual comparison pending. |

### Visual verification limits and fixes

- The browser document and PWA manifest now use the approved light background token for their theme color instead of Flutter's default blue. The phone preview wrapper still renders its own blue status strip, so this remains a visible preview-only difference.
- The in-app preview screenshot is displayed in the audit session. It could not be exported to a project screenshot file because the extension's screenshot command returned a recording error. No fabricated or widget-test screenshot is counted as a live capture.
- The preview's click API focuses fields and buttons but does not invoke them. This prevents reaching the other screens for same-viewport screenshot pairs in this session. Their page-specific visual differences remain unchecked.

