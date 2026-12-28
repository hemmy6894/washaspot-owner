import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_controller.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';
import '../../sites/pages/connect_router_page.dart';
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
  Future<OwnerRouter>? _routerFuture;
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
          try {
            final actions = await actionRepository.fetchRouterActionHistory(
              routerId: routerId,
            );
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
    if (_isApiRouter) return _buildApi(context);
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final router = widget.router;
    final isApiRouter =
        router.routerId != null &&
        context.read<AuthRepository>() is! FixtureOwnerRepository;
    final isStale = !isApiRouter && router.minutesSinceReport > 5;
    final routerTitle = router.name.replaceFirst(
      'Router',
      strings.text('router'),
    );
    return FutureBuilder<OwnerRouter>(
      future: _routerFuture,
      builder: (context, routerSnapshot) {
        final record = routerSnapshot.data;
        final requiresSetup =
            isApiRouter &&
            (record?.status != 'REACHABLE' ||
                record?.guestReadiness != 'READY');
        return Scaffold(
          appBar: OwnerAppBar(
            title: isStale ? strings.text('routerNotResponding') : routerTitle,
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 3, 18, 18),
                    children: [
                      Text(
                        isApiRouter
                            ? '${router.site} · ${record?.lastSeenAt == null ? strings.text('routerStatusNotReported') : strings.text('lastReportedPlural', {'count': DateTime.now().difference(record!.lastSeenAt!).inMinutes.clamp(0, 999999)})}'
                            : '${router.site} · ${strings.text('lastReportedPlural', {'count': router.minutesSinceReport})}',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 17),
                      if (router.routerId == null) ...[
                        NoticeCard(
                          title: strings.text('routerDetailsUnavailable'),
                          message: strings.text('routerActionUnavailable'),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: Icons.info_outline_rounded,
                        ),
                      ] else if (isApiRouter) ...[
                        Builder(
                          builder: (context) {
                            final detail = routerSnapshot.hasError
                                ? strings.text('routerHealthUnavailable')
                                : record == null
                                ? strings.text('loading')
                                : strings.text('routerApiStatus', {
                                    'reachability': record.status,
                                    'readiness':
                                        record.guestReadiness ?? 'UNVERIFIED',
                                    'lastSeen':
                                        record.lastSeenAt
                                            ?.toLocal()
                                            .toString() ??
                                        strings.text('notReported'),
                                  });
                            return NoticeCard(
                              title: strings.text('routerRegistered'),
                              message: detail,
                              color: context.ownerColors.warning,
                              surface: context.ownerColors.warningSurface,
                              icon: Icons.info_outline_rounded,
                            );
                          },
                        ),
                      ] else if (isStale) ...[
                        NoticeCard(
                          title: strings.text('weCantReachRouter'),
                          message: strings.text(
                            'routerReachabilityDoesNotMeanWifiOff',
                          ),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: null,
                          showAccentBar: true,
                        ),
                        const SizedBox(height: 10),
                        NoticeCard(
                          title: strings.text('whatToDoNext'),
                          message: strings.text('checkAgainAskOnSite'),
                          color: theme.colorScheme.onSurface,
                          surface: theme.colorScheme.surface,
                          icon: null,
                          borderColor: theme.colorScheme.outline,
                        ),
                      ] else ...[
                        NoticeCard(
                          title: strings.text('guestWifiActive'),
                          message: strings.text('peopleConnected', {
                            'count': 32,
                          }),
                          color: context.ownerColors.success,
                          surface: context.ownerColors.successSurface,
                          icon: null,
                          showAccentBar: true,
                        ),
                        const SizedBox(height: 11),
                        NoticeCard(
                          title: strings.text('existingPassesExpire'),
                          message: strings.text('checkConnectedUsers'),
                          color: theme.colorScheme.onSurface,
                          surface: theme.colorScheme.surface,
                          icon: null,
                          borderColor: theme.colorScheme.outline,
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 9),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: theme.colorScheme.outline),
                    ),
                  ),
                  child: Column(
                    children: [
                      PrimaryButton(
                        label: strings.text(
                          requiresSetup
                              ? 'continueAuthorizedSetup'
                              : isStale
                              ? 'checkRouterStatus'
                              : 'openRouterControls',
                        ),
                        onPressed: requiresSetup
                            ? _editConnection
                            : isStale
                            ? () => _checkRouterStatus(strings)
                            : () => Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      RouterControlsPage(router: router),
                                ),
                              ),
                      ),
                      const SizedBox(height: 4),
                      SecondaryTextButton(
                        label: strings.text(
                          isStale
                              ? 'viewActionHistory'
                              : 'connectedUsersUptime',
                        ),
                        onPressed: isStale
                            ? () => Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      RouterActionHistoryPage(router: router),
                                ),
                              )
                            : () => Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ActiveCustomersPage(router: router),
                                ),
                              ),
                      ),
                      if (isApiRouter && !requiresSetup) ...[
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: _editConnection,
                          child: Text(strings.text('routerConnectionSettings')),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildApi(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final summary = widget.router;
    return FutureBuilder<_ApiRouterDetail>(
      future: _apiDetailFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final record = data?.record;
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
        final unreachable = record?.status == 'UNREACHABLE';
        final ready =
            record?.status == 'REACHABLE' && record?.guestReadiness == 'READY';
        final paused =
            ready && latestConfirmedGuestAction?.action == 'PAUSE_GUEST_WIFI';
        final rebootRecovered =
            ready &&
            !_recoveryDismissed &&
            latestReboot?.status == 'CONFIRMED' &&
            latestReboot?.confirmedAt != null &&
            record?.lastSeenAt != null &&
            record!.lastSeenAt!.isAfter(latestReboot!.confirmedAt!);
        final pendingAction =
            latestGuestAction != null &&
            (latestGuestAction.status == 'REQUESTED' ||
                latestGuestAction.status == 'UNVERIFIED');
        final title = unreachable
            ? strings.text('routerNotResponding')
            : paused
            ? strings.text('guestWifiPaused')
            : rebootRecovered
            ? strings.text('routerBackOnline')
            : record?.displayName.isNotEmpty == true
            ? record!.displayName
            : summary.name;
        final minutesSinceCheck = record?.lastSeenAt == null
            ? null
            : DateTime.now()
                  .difference(record!.lastSeenAt!)
                  .inMinutes
                  .clamp(0, 999999);
        final lastCheck = minutesSinceCheck == null
            ? strings.text('routerNoSuccessfulCheck')
            : strings.text(
                minutesSinceCheck == 1
                    ? 'routerLastSuccessfulCheckOne'
                    : 'routerLastSuccessfulCheck',
                {'count': minutesSinceCheck},
              );
        final subtitle = rebootRecovered
            ? '${record.displayName} · ${strings.text('requestIdLabel')}: ${latestReboot.requestId}'
            : '${summary.site} · $lastCheck';
        final loading = snapshot.connectionState != ConnectionState.done;
        final failed = !loading && record == null;
        return Scaffold(
          appBar: OwnerAppBar(title: title, showDivider: true),
          bottomNavigationBar: _bottomNavigation(),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                    children: [
                      Text(subtitle, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 24),
                      if (loading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(22),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (failed)
                        NoticeCard(
                          title: strings.text('routerDetailsLoadFailed'),
                          message: strings.text('routerDetailsRetryHint'),
                          color: theme.colorScheme.error,
                          surface: context.ownerColors.dangerSurface,
                          icon: Icons.error_outline_rounded,
                        )
                      else if (unreachable) ...[
                        NoticeCard(
                          title: strings.text('weCantReachRouter'),
                          message: strings.text(
                            'routerReachabilityDoesNotMeanWifiOff',
                          ),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: null,
                          showAccentBar: true,
                        ),
                        const SizedBox(height: 12),
                        NoticeCard(
                          title: strings.text('whatToDoNext'),
                          message: strings.text('checkAgainAskOnSite'),
                          color: theme.colorScheme.onSurface,
                          surface: theme.colorScheme.surface,
                          icon: null,
                          borderColor: theme.colorScheme.outline,
                        ),
                      ] else if (!ready)
                        NoticeCard(
                          title: strings.text('routerRegistered'),
                          message: strings.text('routerApiStatus', {
                            'reachability': record!.status,
                            'readiness':
                                record.guestReadiness ?? 'NOT_VERIFIED',
                            'lastSeen': lastCheck,
                          }),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: Icons.info_outline_rounded,
                        )
                      else if (paused) ...[
                        NoticeCard(
                          title: strings.text('pauseConfirmed'),
                          message: strings.text('newGuestSignInsBlocked'),
                          color: context.ownerColors.success,
                          surface: context.ownerColors.successSurface,
                          icon: null,
                          showAccentBar: true,
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: ListTile(
                            title: Text(strings.text('resumeGuestWifi')),
                            subtitle: Text(
                              strings.text(
                                'passesCanReconnectWhenServiceRestored',
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: pendingAction ? null : _reviewResume,
                          ),
                        ),
                      ] else if (rebootRecovered)
                        NoticeCard(
                          title: strings.text('recoveryVerified'),
                          message: strings.text(
                            'deviceReturnedAndPassedHealthCheck',
                          ),
                          color: context.ownerColors.success,
                          surface: context.ownerColors.successSurface,
                          icon: null,
                          showAccentBar: true,
                        )
                      else ...[
                        NoticeCard(
                          title: strings.text('routerGuestVerified'),
                          message: strings.text('routerGuestVerifiedHint'),
                          color: context.ownerColors.success,
                          surface: context.ownerColors.successSurface,
                          icon: null,
                          showAccentBar: true,
                        ),
                        const SizedBox(height: 12),
                        NoticeCard(
                          title: strings.text('existingPassesExpire'),
                          message: strings.text('checkConnectedUsers'),
                          color: theme.colorScheme.onSurface,
                          surface: theme.colorScheme.surface,
                          icon: null,
                          borderColor: theme.colorScheme.outline,
                        ),
                      ],
                      if (!loading &&
                          !failed &&
                          data?.actionsError != null) ...[
                        const SizedBox(height: 12),
                        NoticeCard(
                          title: strings.text('routerActionHistoryUnavailable'),
                          message: strings.text('routerActionHistoryRetryHint'),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: Icons.info_outline_rounded,
                        ),
                      ],
                      if (!loading && !failed && pendingAction) ...[
                        const SizedBox(height: 12),
                        NoticeCard(
                          title: strings.text('actionNotConfirmed'),
                          message: strings.text('doNotRepeatRequest'),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: Icons.pending_outlined,
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: theme.colorScheme.outline),
                    ),
                  ),
                  child: Column(
                    children: [
                      PrimaryButton(
                        label: strings.text(
                          loading
                              ? 'loading'
                              : failed ||
                                    unreachable ||
                                    data?.actionsError != null ||
                                    pendingAction
                              ? 'checkRouterStatus'
                              : !ready
                              ? 'continueAuthorizedSetup'
                              : paused
                              ? 'reviewResume'
                              : rebootRecovered
                              ? 'openRouterDetails'
                              : 'openRouterControls',
                        ),
                        cornerRadius: 12,
                        onPressed: loading
                            ? null
                            : failed ||
                                  unreachable ||
                                  data?.actionsError != null ||
                                  pendingAction
                            ? _refreshApi
                            : !ready
                            ? _editConnection
                            : paused
                            ? _reviewResume
                            : rebootRecovered
                            ? () => setState(() => _recoveryDismissed = true)
                            : _openControls,
                      ),
                      TextButton(
                        onPressed: loading || failed
                            ? null
                            : unreachable ||
                                  paused ||
                                  rebootRecovered ||
                                  pendingAction
                            ? _openActionHistory
                            : _openCustomers,
                        child: Text(
                          strings.text(
                            unreachable || rebootRecovered
                                ? 'viewActionHistory'
                                : paused || pendingAction
                                ? 'viewChangeHistory'
                                : 'viewOwnerSessions',
                          ),
                        ),
                      ),
                      if (!loading &&
                          !failed &&
                          ready &&
                          !unreachable &&
                          !paused &&
                          !rebootRecovered)
                        TextButton(
                          onPressed: _editConnection,
                          child: Text(strings.text('routerConnectionSettings')),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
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

  Widget _bottomNavigation() => OwnerBottomNavigation(
    selectedIndex: 1,
    hasAccess: context.watch<AppController>().hasSubscriptionAccess,
    onDestinationSelected: (index) {
      final app = context.read<AppController>();
      Navigator.of(context).popUntil((route) => route.isFirst);
      app.requestTab(index);
    },
  );

  Future<void> _openControls() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RouterControlsPage(router: widget.router),
      ),
    );
    if (mounted) _refreshApi();
  }

  Future<void> _openCustomers() async {
    final detail = await _apiDetailFuture;
    if (!mounted) return;
    final summary = widget.router;
    Navigator.of(context).push<void>(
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

  void _openActionHistory() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => RouterActionHistoryPage(router: widget.router),
    ),
  );

  Future<void> _reviewResume() async {
    final routerId = widget.router.routerId;
    if (routerId == null) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(),
      builder: (_) =>
          _ResumeReviewSheet(routerId: routerId, router: widget.router),
    );
    if (mounted && confirmed == true) _refreshApi();
  }

  void _checkRouterStatus(AppStrings strings) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          strings.text(
            widget.router.routerId == null
                ? 'routerDetailsUnavailable'
                : 'routerStillUnreachable',
          ),
        ),
      ),
    );
  }

  Future<void> _editConnection() async {
    final routerId = widget.router.routerId;
    if (routerId == null) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ConnectRouterPage(
          siteName: widget.router.site,
          existingRouterId: routerId,
          existingRouterName: widget.router.name,
        ),
      ),
    );
    if (mounted) {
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

class _ResumeReviewSheet extends StatefulWidget {
  const _ResumeReviewSheet({required this.routerId, required this.router});

  final String routerId;
  final RouterSummary router;

  @override
  State<_ResumeReviewSheet> createState() => _ResumeReviewSheetState();
}

class _ResumeReviewSheetState extends State<_ResumeReviewSheet> {
  RouterActionImpactPreview? _impact;
  RouterActionSnapshot? _action;
  String? _idempotencyKey;
  String? _errorKey;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _advance();
    });
  }

  Future<void> _advance() async {
    if (_action?.status == 'CONFIRMED') {
      Navigator.of(context).pop(true);
      return;
    }
    final repository = context.read<RouterActionRepository>();
    setState(() {
      _working = true;
      _errorKey = null;
    });
    try {
      if (_impact == null) {
        final preview = await repository.fetchRouterActionImpact(
          routerId: widget.routerId,
          action: 'RESUME_GUEST_WIFI',
        );
        if (preview.previewId.isEmpty ||
            preview.action != 'RESUME_GUEST_WIFI') {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        if (mounted) setState(() => _impact = preview);
      } else if (_action == null) {
        _idempotencyKey ??=
            'resume-${widget.routerId}-${DateTime.now().microsecondsSinceEpoch}';
        final result = await repository.requestRouterAction(
          routerId: widget.routerId,
          action: 'RESUME_GUEST_WIFI',
          impactPreviewId: _impact!.previewId,
          idempotencyKey: _idempotencyKey!,
        );
        if (result.requestId.isEmpty) {
          throw const OwnerRepositoryException('invalidApiResponse');
        }
        if (mounted) setState(() => _action = result);
      } else {
        final result = await repository.fetchRouterActionStatus(
          routerId: widget.routerId,
          requestId: _action!.requestId,
        );
        if (mounted) setState(() => _action = result);
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          if (error.apiCode == 'IMPACT_PREVIEW_STALE') {
            _impact = null;
            _idempotencyKey = null;
            _errorKey = 'impactPreviewExpired';
          } else {
            _errorKey = error.messageKey;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final status = _action?.status;
    final confirmed = status == 'CONFIRMED';
    final failed = status == 'FAILED';
    return PopScope(
      canPop: !_working,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height,
        child: Scaffold(
          appBar: OwnerAppBar(
            title: strings.text(switch (status) {
              'CONFIRMED' => 'resumeConfirmed',
              'REQUESTED' => 'resumeRequested',
              'UNVERIFIED' || 'FAILED' => 'actionNotConfirmed',
              _ => 'resumeGuestWifiQuestion',
            }),
            showDivider: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: _working
                  ? null
                  : () => Navigator.of(context).pop(false),
            ),
          ),
          bottomNavigationBar: OwnerBottomNavigation(
            selectedIndex: 1,
            hasAccess: context.watch<AppController>().hasSubscriptionAccess,
            onDestinationSelected: (index) {
              final app = context.read<AppController>();
              Navigator.of(context).popUntil((route) => route.isFirst);
              app.requestTab(index);
            },
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.router.name} · ${_action == null ? widget.router.site : '${strings.text('requestIdLabel')}: ${_action!.requestId}'}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: ListView(
                      children: [
                        if (_action == null)
                          NoticeCard(
                            title: strings.text('routerReachable'),
                            message: strings.text(
                              'newSignInsEnabledAfterConfirmation',
                            ),
                            color: context.ownerColors.success,
                            surface: context.ownerColors.successSurface,
                            showAccentBar: true,
                          ),
                        if (_impact != null &&
                            _action == null &&
                            _impact!.warnings.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          NoticeCard(
                            title: strings.text('impactPreview'),
                            message: _impact!.warnings.join(' '),
                            color: context.ownerColors.warning,
                            surface: context.ownerColors.warningSurface,
                          ),
                        ],
                        if (_action == null) ...[
                          const SizedBox(height: 12),
                          NoticeCard(
                            title: strings.text('originalExpiryApplies'),
                            message: strings.text('unexpiredPassesHint'),
                            color: theme.colorScheme.onSurface,
                            surface: theme.colorScheme.surface,
                            borderColor: theme.colorScheme.outline,
                            icon: null,
                          ),
                        ],
                        if (_action != null) ...[
                          const SizedBox(height: 12),
                          NoticeCard(
                            title: confirmed
                                ? strings.text('resumeConfirmed')
                                : strings.text(
                                    failed
                                        ? 'actionNotConfirmed'
                                        : 'awaitingVerification',
                                  ),
                            message: _action!.safeSummary.isEmpty
                                ? strings.text('doNotRepeatRequest')
                                : _action!.safeSummary,
                            color: confirmed
                                ? context.ownerColors.success
                                : context.ownerColors.warning,
                            surface: confirmed
                                ? context.ownerColors.successSurface
                                : context.ownerColors.warningSurface,
                          ),
                        ],
                        if (_errorKey != null) ...[
                          const SizedBox(height: 12),
                          NoticeCard(
                            title: strings.text('routerActionUnavailable'),
                            message: strings.text(_errorKey!),
                            color: context.ownerColors.warning,
                            surface: context.ownerColors.warningSurface,
                          ),
                        ],
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: strings.text(
                      _working
                          ? 'loading'
                          : confirmed
                          ? 'returnToRouter'
                          : _impact == null
                          ? 'reviewRouterImpact'
                          : _action == null
                          ? 'confirmResume'
                          : 'checkStatus',
                    ),
                    onPressed: _working ? null : _advance,
                    cornerRadius: 12,
                  ),
                  SecondaryTextButton(
                    label: strings.text(
                      _action == null ? 'keepWifiPaused' : 'returnToRouter',
                    ),
                    onPressed: _working
                        ? null
                        : () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
