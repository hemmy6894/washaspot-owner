import '../../sites/location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../sites/pages/connect_router_page.dart';
import '../widgets/guest_setup_sheet.dart';
import '../../plans/pages/wifi_plans_page.dart';
import 'active_customers_page.dart';
import 'router_action_history_page.dart';
import 'router_controls_page.dart';

class RouterDetailPage extends StatefulWidget {
  const RouterDetailPage({super.key, required this.router});

  final RouterSummary router;

  @override
  State<RouterDetailPage> createState() => _RouterDetailPageState();
}

class _RouterDetailPageState extends State<RouterDetailPage> {
  String? _wifi;
  Future<_ApiRouterDetail>? _apiDetailFuture;
  bool _recoveryDismissed = false;

  bool get _isApiRouter =>
      widget.router.routerId != null &&
      context.read<AuthRepository>() is! FixtureOwnerRepository;

  @override
  void initState() {
    super.initState();
    if (_isApiRouter) _loadApi();
  }

  void _loadApi() {
    final routerId = widget.router.routerId!;
    final routerRepository = context.read<RouterSetupRepository>();
    final actionRepository = context.read<RouterActionRepository>();
    _apiDetailFuture = Future<_ApiRouterDetail>.delayed(
      Duration.zero,
      () async {
        try {
          final record = await routerRepository.fetchRouter(routerId);
          if (record.routerId != routerId ||
              (widget.router.siteId != null &&
                  record.siteId.isNotEmpty &&
                  record.siteId != widget.router.siteId)) {
            throw const OwnerRepositoryException('invalidApiResponse');
          }
          _wifi = record.guestWifiName;
          try {
            final actions = await actionRepository.fetchRouterActionHistory(
              routerId: routerId,
            );
            final restart = _latestAction(actions, const {'REBOOT'});
            if (restart != null && restart.status == 'REQUESTED') {
              final checked = await actionRepository.fetchRouterActionStatus(
                routerId: routerId,
                requestId: restart.requestId,
              );
              if (checked.action != restart.action ||
                  checked.requestId != restart.requestId) {
                throw const OwnerRepositoryException('invalidApiResponse');
              }
              return _ApiRouterDetail(
                record: record,
                actions: [
                  for (final item in actions)
                    if (item.requestId == restart.requestId) checked else item,
                ],
              );
            }
            return _ApiRouterDetail(record: record, actions: actions);
          } catch (error) {
            return _ApiRouterDetail(record: record, actionsError: error);
          }
        } catch (error) {
          return _ApiRouterDetail(routerError: error);
        }
      },
    );
  }

  void _refreshApi() => setState(_loadApi);

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context), summary = widget.router;
    final strings = AppStrings.of(context);
    if (summary.routerId == null) {
      return u.page(summary.name, [
        u.note(Icons.info_outlined, strings.text('routerDetailsUnavailable')),
      ]);
    }
    final demo = !_isApiRouter;
    return FutureBuilder<_ApiRouterDetail>(
      future: _apiDetailFuture,
      initialData: demo
          ? _ApiRouterDetail(
              record: OwnerRouter(
                routerId: summary.routerId!,
                siteId: summary.siteId ?? '',
                displayName: summary.name,
                status: summary.minutesSinceReport > 5
                    ? 'UNREACHABLE'
                    : 'REACHABLE',
                guestReadiness: 'READY',
                reporting: summary.minutesSinceReport <= 5,
                lastSeenAt: DateTime.now().subtract(
                  Duration(minutes: summary.minutesSinceReport),
                ),
              ),
            )
          : null,
      builder: (context, snapshot) {
        if (!demo && snapshot.connectionState != ConnectionState.done) {
          return u.page(summary.name, [
            const Center(child: CircularProgressIndicator()),
          ]);
        }
        final data = snapshot.data;
        final record = data?.record;
        if (record == null) {
          return u.page(summary.name, [
            u.error(data?.routerError, retryAction: _refreshApi),
          ]);
        }
        final actions = data?.actions;
        final latestGuestAction = _latestAction(actions, const {
          'PAUSE_GUEST_WIFI',
          'RESUME_GUEST_WIFI',
        });
        final latestConfirmedGuestAction = _latestAction(actions, const {
          'PAUSE_GUEST_WIFI',
          'RESUME_GUEST_WIFI',
        }, confirmedOnly: true);
        final latestReboot = _latestAction(actions, const {'REBOOT'});
        final unreachable = record.status == 'UNREACHABLE';
        final ready =
            record.status == 'REACHABLE' && record.guestReadiness == 'READY';
        final checksRemaining = record.status == 'REACHABLE' && !ready;
        final paused =
            ready &&
            (record.guestSignInsPaused ??
                (latestConfirmedGuestAction?.action == 'PAUSE_GUEST_WIFI'));
        final rebootRecovered =
            ready &&
            !_recoveryDismissed &&
            latestReboot?.status == 'CONFIRMED' &&
            latestReboot?.confirmedAt != null &&
            record.lastSeenAt != null &&
            record.lastSeenAt!.isAfter(latestReboot!.confirmedAt!);
        final pendingAction =
            latestGuestAction != null &&
            (latestGuestAction.status == 'REQUESTED' ||
                latestGuestAction.status == 'UNVERIFIED');

        final reported = !unreachable && record.reporting == true;
        final pendingReboot = latestReboot?.status == 'REQUESTED';
        final blocked =
            data?.actionsError != null || pendingAction || pendingReboot;
        final count = record.activeSessionCount;
        final canSetup =
            !unreachable &&
            context.read<RouterSetupRepository>() is GuestSetupRepository;
        final siteId = record.siteId.isEmpty ? summary.siteId : record.siteId;
        final guest = unreachable
            ? '—'
            : paused
            ? u.l('Paused', 'Imesitishwa')
            : ready
            ? u.verified
            : u.l('Not verified', 'Bado');
        final name = record.displayName.isEmpty
            ? summary.name
            : record.displayName;
        return u.heroPage(
          name,
          [
            if (summary.site.isNotEmpty) summary.site,
            record.model ?? 'MikroTik',
          ].join('  ·  '),
          [
            u.box(
              u.col([
                u.lane([
                  u.disc(Icons.router_outlined, d: 43),
                  u.sp(12),
                  Expanded(
                    child: u.col([
                      u.fit(
                        u.txt(
                          u.l('Router status', 'Hali ya ruta'),
                          17,
                          u.ink,
                          bold,
                        ),
                      ),
                      u.gap(3),
                      u.txt(u.lastSeen(record.lastSeenAt), 13, u.muted),
                    ]),
                  ),
                  u.sp(4),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: u.fit(
                        u.badge(
                          unreachable
                              ? u.l('Offline', 'Haipo')
                              : reported
                              ? u.online
                              : record.status == 'REACHABLE'
                              ? u.l('Reachable', 'Inapatikana')
                              : u.l('Saved', 'Imesajiliwa'),
                          type: reported ? 0 : 1,
                        ),
                      ),
                    ),
                  ),
                ]),
                u.gap(16),
                u.line(),
                u.gap(15),
                u.lane([
                  u.ico(Icons.wifi_rounded, 19, u.muted),
                  u.sp(8),
                  Expanded(
                    child: u.txt(
                      u.l('Guest Wi-Fi', 'Wi-Fi ya wageni'),
                      14,
                      u.muted,
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: u.fit(
                        u.txt(
                          guest,
                          15,
                          paused || !ready ? u.v.warning : u.accent,
                          bold,
                        ),
                      ),
                    ),
                  ),
                ]),
              ]),
              x: 16,
              y: 17,
            ),
            u.gap(20),
            if (unreachable || paused || rebootRecovered) ...[
              u.banner(
                unreachable
                    ? Icons.wifi_off_rounded
                    : paused
                    ? Icons.pause_rounded
                    : Icons.check_rounded,
                unreachable
                    ? u.l('Router unreachable', 'Ruta haipatikani')
                    : paused
                    ? u.l('Guest access paused', 'Wi-Fi imesitishwa')
                    : u.l('Back online', 'Ruta imerudi'),
                unreachable
                    ? u.l(
                        'Check power and the internet cable.',
                        'Kagua umeme na kebo ya intaneti.',
                      )
                    : paused
                    ? u.l(
                        'New guests cannot sign in.',
                        'Wageni wapya hawawezi kuingia.',
                      )
                    : u.l(
                        'Restart confirmed by the router.',
                        'Ruta imethibitisha kuwaka tena.',
                      ),
                warn: unreachable || paused,
              ),
              u.gap(14),
            ] else ...[
              u.h(u.l('Manage Wi-Fi', 'Simamia Wi-Fi')),
              u.gap(10),
            ],
            if (blocked) ...[
              u.banner(
                Icons.schedule,
                strings.text(
                  pendingAction || pendingReboot
                      ? 'actionNotConfirmed'
                      : 'routerActionHistoryUnavailable',
                ),
                strings.text(
                  pendingAction || pendingReboot
                      ? 'doNotRepeatRequest'
                      : 'routerActionHistoryRetryHint',
                ),
                warn: true,
              ),
              u.gap(14),
            ],
            u.group([
              u.item(
                Icons.people_alt_outlined,
                u.connected,
                unreachable || count == null
                    ? u.unavailable
                    : u.l('$count online', '$count mtandaoni'),
                onTap: _openCustomers,
              ),
              if (siteId != null)
                u.item(
                  Icons.confirmation_number_outlined,
                  u.l('Wi-Fi plans', 'Vifurushi vya Wi-Fi'),
                  u.l('Bundles and vouchers', 'Vifurushi na vocha'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: OwnerAppBar(title: summary.site),
                        body: WiFiPlansPage(siteId: siteId),
                      ),
                    ),
                  ),
                ),
              if (canSetup)
                u.item(
                  Icons.tune_rounded,
                  u.l('Guest Wi-Fi setup', 'Usanidi wa Wi-Fi'),
                  record.guestWifiName ??
                      u.l('Setup and checks', 'Usanidi na ukaguzi'),
                  onTap: () =>
                      _openGuestSetup(summary.routerId!, checksRemaining),
                ),
            ]),
            u.gap(17),
            u.primary(
              unreachable
                  ? u.l('Check connection', 'Kagua muunganisho')
                  : blocked
                  ? strings.text('checkRouterStatus')
                  : checksRemaining
                  ? strings.text('viewSetupChecks')
                  : !ready
                  ? u.l('Connect router', 'Unganisha ruta')
                  : paused
                  ? u.l('Review resume', 'Kagua kuwasha')
                  : u.controls,
              ic: unreachable || blocked
                  ? Icons.refresh_rounded
                  : Icons.settings_input_antenna_rounded,
              onPressed: unreachable || blocked
                  ? _refreshApi
                  : checksRemaining
                  ? () => _editConnection(reviewChecks: true)
                  : !ready
                  ? _editConnection
                  : paused
                  ? _reviewResume
                  : _openControls,
            ),
            if (!paused && !rebootRecovered)
              u.secondary(
                u.l('Connection settings', 'Mipangilio ya muunganisho'),
                onPressed: _editConnection,
              ),
          ],
          parent: summary.site.isEmpty ? u.sites : summary.site,
          icon: Icons.history_rounded,
          label: u.history,
          action: _openActionHistory,
          refresh: () async {
            if (!demo) {
              _refreshApi();
              await _apiDetailFuture;
            }
          },
        );
      },
    );
  }

  RouterActionSnapshot? _latestAction(
    List<RouterActionSnapshot>? actions,
    Set<String> kinds, {
    bool confirmedOnly = false,
  }) {
    if (actions == null) return null;
    for (final action in actions) {
      if (kinds.contains(action.action) &&
          (!confirmedOnly || action.status == 'CONFIRMED')) {
        return action;
      }
    }
    return null;
  }

  Future<void> _openGuestSetup(String routerId, bool checksRemaining) async {
    final viewChecks = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => GuestSetupSheet(
        caption: "${widget.router.site}  ·  ${widget.router.name}",
        ssid: _wifi,
        routerId: routerId,
        showSetupChecks: checksRemaining,
      ),
    );
    if (!mounted || widget.router.routerId != routerId) return;
    // Guest test evidence and overall router readiness are separate API states.
    if (viewChecks == true) {
      await _editConnection(reviewChecks: true);
    } else {
      _refreshApi();
    }
  }

  Future<void> _openControls() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RouterControlsPage(router: widget.router),
      ),
    );
    if (mounted && _isApiRouter) {
      setState(() => _recoveryDismissed = true);
      _refreshApi();
    }
  }

  Future<void> _openCustomers() async {
    final detail = await _apiDetailFuture;
    if (!mounted) return;
    final summary = widget.router;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ActiveCustomersPage(
          router: RouterSummary(
            name: summary.name,
            site: summary.site,
            minutesSinceReport: summary.minutesSinceReport,
            routerId: summary.routerId,
            siteId: detail?.record?.siteId ?? summary.siteId,
          ),
        ),
      ),
    );
  }

  Future<void> _openActionHistory() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => RouterActionHistoryPage(router: widget.router),
      ),
    );
    if (mounted && _isApiRouter) _refreshApi();
  }

  Future<void> _reviewResume() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RouterActionReview(
          router: widget.router,
          action: 'RESUME_GUEST_WIFI',
        ),
      ),
    );
    if (mounted && _isApiRouter) _refreshApi();
  }

  Future<void> _editConnection({bool reviewChecks = false}) async {
    final routerId = widget.router.routerId;
    if (routerId == null) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ConnectRouterPage(
          siteName: widget.router.site,
          siteId: widget.router.siteId,
          guestWifiName: _wifi,
          existingRouterId: routerId,
          existingRouterName: widget.router.name,
          reviewChecks: reviewChecks,
        ),
      ),
    );
    if (mounted && _isApiRouter) {
      setState(() {
        _loadApi();
      });
    }
  }
}

class _ApiRouterDetail {
  const _ApiRouterDetail({
    this.record,
    this.actions,
    this.routerError,
    this.actionsError,
  });

  final OwnerRouter? record;
  final List<RouterActionSnapshot>? actions;
  final Object? routerError;
  final Object? actionsError;
}
