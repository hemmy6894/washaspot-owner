# WashaSpot Owner production readiness audit

Audit date: 27 December 2026. Scope: 45 launch PAGE IDs and 57 launch STATE/INLINE STATE IDs. IDs 24B, 24E, and 26 are deferred. The [coverage checklist](coverage_checklist.md) has every launch ID, page file or parent page, UI opening path or trigger, and local test status. This report distinguishes local implementation from production behavior.

## Result

**Not ready for full production go-live.** The 45 PAGE IDs and 57 STATE/INLINE STATE IDs are accounted for in code and the checklist. That is not a claim that all 102 have been walked in a running app or visually verified. Only sign-in was captured in Chrome, and its theme did not match the PDF target. Android, authenticated production owner flows, payment settlement, voucher redemption, router guest sign-in/accounting, physical pairing, and command readback remain unchecked. The approved 99/100 target has no evidence-based score yet.

The former **44 page files versus 45 PAGE labels** discrepancy was a classification and missing-file issue: PAGE **18 (APs and uptime)** and PAGE **18A (uptime event history)** needed their own files, while `router_setup_page.dart` had represented states of PAGE **08 (Connect a router)** and was not a separate launch PAGE. The current inventory has 45 distinct files for the 45 launch PAGE IDs. `accept_invitation_page.dart` is one additional operational email-link page outside the labeled 45, so a raw `*_page.dart` count is now 46.

## Local fixes in this audit

| Workflow | Change | Evidence |
| --- | --- | --- |
| Entry links and recovery | Laravel owner recovery email now points to `/owner/?recovery_token=...`. Flutter consumes that token, allows return to sign-in, and strips the URL. Agent invitations open `/owner/invitation?token=...`; the page handles new and existing accounts and reports success only after the API confirms acceptance. | Laravel auth feature test; Flutter API and widget tests |
| Locations to router | Site detail uses one device card and actual router/AP counts; a registered router card opens its saved ID. Duplicate serial handling resolves the existing owner-scoped router instead of claiming a new registration. The unverified router offers Continue to authorized setup and enters PAGE 08 with its existing ID. Setup shows the real router name, distinguishes checks that have not run from unverified results, and selects manual connection when the API says automatic pairing is unavailable. A failed initial status read offers Retry instead of Start setup. | Flutter repository and widget tests; Laravel owner router tests |
| Agent contract | OpenAPI `AgentPatch` now includes backend-supported voucher batch assignments and ACTIVE/INACTIVE status. | JSON parsed; all references resolved; route comparison below |
| Web publication | Flutter Web release bundle uses `<base href="/owner/">` and production API base URL. Laravel has `/owner` and `/owner/invitation` entry routes. | Web build and local front-controller smoke test; production `/owner/` and invitation shell later returned 200 |

## Verification evidence

| Check | Outcome |
| --- | --- |
| Flutter static analysis | `dart analyze` passed, no issues; `flutter analyze` could not update a Homebrew SDK cache file under the workspace sandbox |
| Flutter tests | 54 passed |
| Laravel tests | 81 passed, 901 assertions |
| Laravel Pint | Passed |
| OpenAPI | OpenAPI 3.1 JSON parsed; 98 operations match 98 `/api/v1` routes by method and normalized path; 853 references resolved |
| Flutter Web release build | Passed for `/owner/`; [publishable ZIP](../build/washaspot-owner-web.zip) and [bundle directory](../build/web) |
| Local Laravel entry route | `/owner` served 200. The PHP dev server's static router returned 404 for `/owner/invitation`, while `/index.php/owner/invitation` served 200. Verify the normal URL through production Nginx after publishing. |
| Production read-only HTTP | After the Nginx index fix, `/owner/`, `/owner/index.html`, `/owner/main.dart.js`, `/owner/invitation?token=invalid`, and `/up` return 200. No authenticated production workflow was run by this audit. |
| Visual evidence | [Sign-in side-by-side](visual_audit/compare_01_sign_in.md) and [user's router setup screenshots against handoff sheets 08–09](visual_audit/compare_08b_09_router_setup.md). The later deployed capture confirms the corrected router name and untouched-check labels, and shows private PASSED with guest UNVERIFIED. The reference and capture viewports differ, so there is no 99/100 visual score. The latest local accounting-sequencing fix has not been captured after deployment. |

The original PDF in Downloads was blocked by macOS file access in this session. The audit used the 29 handoff PNG sheets already stored under `docs/visual_audit/reference/`. Their labels were cross-checked with the 45/57 checklist; this is weaker evidence than reopening the source PDF directly. Chrome computer-use clicks also failed intermittently, preventing a reliable page-by-page live walkthrough. These are explicit verification gaps, not silent visual passes.

### Router 01H on the deployed system

The earlier owner screenshot showed `UNKNOWN` private reachability, `NOT_VERIFIED` guest readiness and no last-seen time. Registration alone does not contact RouterOS. The operator has since installed the peer timer, confirmed WireGuard's persistent service and public key, and enabled bootstrap in Laravel's cached configuration. The server also returned health 200. These checks establish the server prerequisites for pairing a new router; no new physical pairing was observed in this audit. The legacy `ROUTEROS_ROUTER_ID` remains null. The rebuilt Flutter page opens PAGE 08 for an existing ID without registering another router. Its owner can enter an existing private REST connection once in the app; the backend stores the per-router password encrypted and then runs the separate private identity check. A later owner screenshot of Router 04 showed its private connection as verified, while guest sign-in and accounting were still waiting for a test session. The current REST pilot returns `UNVERIFIED` for those guest checks, so the UI must not claim full guest readiness.

## Prioritized gaps

### Why actions are unavailable now

| Action seen in the app | Current boundary | Required production work |
| --- | --- | --- |
| Automatic router setup | The timer is active and cached Laravel config now reports `bootstrap_enabled=true`; no physical pairing has been observed | Use the rebuilt Owner app to read the per-router `automatic_setup_available` field. On a separately authorized lab router, run the one-paste script and confirm claim, peer installation, and private identity verification. The server preflight alone does not prove that full sequence. |
| Guest sign-in and accounting checks | `RouterOsRestGateway::verify` deliberately returns `UNVERIFIED` for both; a private serial read alone cannot prove them | Implement and test a real guest login/session and accounting evidence source tied to this owner, site and router. |
| Pause, resume, reboot and shutdown | Direct `routeros_rest` driver is read-only; no command/readback gateway is deployed | Implement an authorized command adapter with request IDs and confirmed readback. Keep shutdown behind its separate staging and on-site recovery gates. |
| Voucher issue/revoke and bandwidth application | No private provisioner or RADIUS/router confirmation transport | Implement idempotent provisioning, redemption/reconnect/expiry evidence, revocation readback and bandwidth application confirmation on a lab router. |
| AP health and uptime | API returns `NETWORK_TELEMETRY_UNAVAILABLE` | Supply approved AP inventory and telemetry data source. |
| Payment outcomes | Provider callback and status mapping exist, but actual production enablement and settlement were not observed here | Perform an explicitly authorized provider test and reconcile pending/confirmed/failed attempts before launch. |

These are backend/infrastructure dependencies. Turning a UI button on or changing a single flag would not produce verified guest access or safe router commands.

| Priority | Flow and exact source | Gap / acceptance condition |
| --- | --- | --- |
| P0 | Owner Web route: Laravel `routes/web.php`, Flutter `build/web`, production `/owner/` | The shell and static assets now return 200. Recovery and invitation delivery, link state, authenticated owner flows, and the newly rebuilt router-setup UI remain unverified or unpublished. |
| P0 | Router provisioning: Laravel `app/Http/Controllers/Api/RouterOperationsController.php`, `app/Services/RouterGatewayClient.php`, `app/Services/RouterOsRestGateway.php`, `docs/operations-runbook.md`; `/api/v1/owner/routers/{routerId}/verifications/*` | Private serial read exists and the operator enabled the bootstrap prerequisite, but physical automatic pairing, guest sign-in, accounting, voucher enforcement, and safe command readback are not proven. Keep router command and voucher sales gates off until the documented lab checks pass. |
| P0 | Router backup and guest setup: Laravel `app/Services/RouterBootstrapScript.php`, Owner PAGE 08B, RouterOS HotSpot/RADIUS | The current one-paste command configures private management only. It does not create and securely export a restorable backup or configure an isolated guest network. A new owner cannot be expected to discover WebFig backup steps. Add a guided installer flow with preflight, encrypted backup and recovery instructions, guest interface selection, and explicit confirmation of the resulting configuration before calling self-service router setup complete. Never expose a backup password or private key in ordinary owner responses. |
| P0 | Voucher lifecycle: Laravel `app/Http/Controllers/Api/VoucherController.php`; `/api/v1/owner/voucher-batches` and revocations | Provisioning/revocation transport is unavailable. Prove batch 20 and 30 issuance, READY-only code exposure, redemption, reconnect without timer reset, expiry, retry without duplicate issuance, and revocation on authorized lab infrastructure. No live voucher issued here. |
| P0 | Subscription and guest money: owner renewal routes, PalmPesa callbacks, Flutter `lib/features/subscription/widgets/renewal_payment_sheet.dart` | Tests cover pending and confirmed response mapping, but no real provider settlement, webhook receipt, reconciliation, or duplicate-attempt recovery was observed. Keep payment launch contingent on authorized end-to-end validation. |
| P1 | Visual parity: Flutter `lib/features/**/pages/*`, handoff reference PNGs, `docs/visual_audit` | 44 pages and 57 states lack same-viewport/theme/fixture Chrome screenshot pairs; no page-level 99/100 determination. Complete English/Kiswahili in light/dark with matching reference captures. |
| P1 | AP and uptime: `/api/v1/owner/sites/{siteId}/aps`, `/uptime`; Flutter `lib/features/sites/pages` | AP setup/telemetry report unavailable; validate real AP inventory, compatibility, uptime, and event history before claiming these screens work live. |
| P1 | Production operations: `docs/operations-runbook.md`, server environment and systemd | The user confirmed `routeros_rest` is selected, both router connection/onboarding migrations ran, and `routers:sync-wireguard` is present. WireGuard's `wg-quick@wg-washaspot` service is active with persistent config. The installed peer timer is active and its oneshot service exited successfully. The configured server public key matches `wg show`; HTTPS bootstrap base URL, public endpoint, port 51820, and management IP 10.77.0.1 are set. Laravel cached config now reports `bootstrap_enabled=true`, the timer is active, and `/up` returned 200. Queue, schedule, mail, backups and rollback remain unverified. |
| P2 | Reports, integrations and branding: corresponding owner API controllers and Flutter settings/sales pages | Local API/UI tests pass; production owner reads, authorized exports, integration metadata, and branding draft/publish remain unverified. Do not publish branding during audit. |

## Workflow order after deployment

1. Open `/owner/` and `/owner/invitation` in Chrome. Verify registration, MFA sign-in, recovery, invitation, pending subscription lock, Dashboard and sign-out with a designated test owner. Confirm email links, language, theme, Back and reload.
2. Open Sites → location → existing router. Verify duplicate serial points to the same owner router. On an authorized lab router, complete pairing and separate private reachability, guest sign-in and accounting checks. Keep commands disabled until readback is proven.
3. Create/read plans and profiles, then use an authorized lab voucher batch of 20 and 30. Verify issuance ID reuse, READY-only codes, export of the existing batch, redemption, reconnect, expiry and retry without duplicate issuance.
4. With an authorized payment test, reconcile pending and confirmed owner renewal and guest sales separately. Then check reports, agents, roles, audit, templates, integrations and branding draft. Capture each screen/state in both languages and themes against its reference.

No live charge, voucher issuance, router command, branding publication, or production change was performed in this audit.

## User-run deployment and read-only checks

Commit and push both local trees yourself first. The following commands are for your controlled deployment; inspect the destination and take a backup before changing production files.

```sh
# Mac: upload only the already-built Flutter Web artifact
scp '/Users/hemedimanyinja/Documents/ChatGPT/Microtik App/washaspot-owner/build/washaspot-owner-web.zip' root@washa.baokiswahili.com:/tmp/washaspot-owner-web.zip
```

```sh
# Ubuntu server: after your backend commit is available on main
cd /var/www/washaspot
git status --short
git pull --ff-only origin main
php artisan migrate:status
unzip -l /tmp/washaspot-owner-web.zip | head
mkdir -p /tmp/washaspot-owner-release
unzip -q -o /tmp/washaspot-owner-web.zip -d /tmp/washaspot-owner-release
test -f /tmp/washaspot-owner-release/index.html
sudo install -d -o www-data -g www-data /var/www/washaspot/public/owner
sudo rsync -a --chown=www-data:www-data /tmp/washaspot-owner-release/ /var/www/washaspot/public/owner/
```

Set `OWNER_APP_URL=https://washa.baokiswahili.com/owner` privately in the server environment, then rebuild the Laravel config cache as the PHP worker. Confirm the production web server routes the invitation path to Laravel when no static file exists. These are read-only checks after publication:

```sh
cd /var/www/washaspot
sudoedit .env
sudo php artisan config:clear
sudo -u www-data sh -c 'umask 077; php artisan config:cache'
```

Run a pending migration only after your database backup and migration review. None of this audit's Laravel changes adds a migration. A separate existing router migration may still be pending on a server that has not received the earlier router rollout.

```sh
cd /var/www/washaspot
git rev-parse --short HEAD
php artisan migrate:status
php artisan route:list --path=owner --except-vendor
systemctl status washaspot-router-peers.timer --no-pager
curl -sS -o /dev/null -w 'owner %{http_code}\n' https://washa.baokiswahili.com/owner/
curl -sS -o /dev/null -w 'invite %{http_code}\n' 'https://washa.baokiswahili.com/owner/invitation?token=invalid'
curl -sS -o /dev/null -w 'health %{http_code}\n' https://washa.baokiswahili.com/up
```

The invitation URL with an invalid token should render the Flutter shell (HTTP 200), then show a safe invalid-link state in the app; it must not accept the invitation. Never paste a real invitation/recovery token, provider key, RouterOS password, or `.env` contents into a shared log.

### Automatic router pairing timer after the backend commit is deployed

The server preflight confirmed `wg-quick@wg-washaspot` active, `/etc/wireguard/wg-washaspot.conf` present, both router migrations ran, and the Artisan peer installer exists. The operator installed the versioned unit files and confirmed the timer active and the oneshot service successful. The configured public key matches the live interface. The installation commands are retained below for another server:

```sh
cd /var/www/washaspot
sudo install -o root -g root -m 644 docs/systemd/washaspot-router-peers.service /etc/systemd/system/washaspot-router-peers.service
sudo install -o root -g root -m 644 docs/systemd/washaspot-router-peers.timer /etc/systemd/system/washaspot-router-peers.timer
sudo systemctl daemon-reload
sudo systemctl enable --now washaspot-router-peers.timer
sudo systemctl start washaspot-router-peers.service
systemctl status washaspot-router-peers.service washaspot-router-peers.timer --no-pager
```

The operator completed those server checks and confirmed `ROUTER_BOOTSTRAP_ENABLED=true` in cached config. This enables automatic **private pairing** for new routers; the script, claim, peer install, and identity check still require a separately authorized physical-router test. It does not make guest login, accounting, vouchers or router commands work.
