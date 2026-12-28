import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../routers/pages/router_detail_page.dart';
import 'access_point_detail_page.dart';
import 'access_point_setup_page.dart';
import 'access_point_uptime_page.dart';
import 'connect_router_page.dart';

class SiteDetailPage extends StatefulWidget {
  const SiteDetailPage({super.key, required this.siteName, this.siteId});

  final String siteName;
  final String? siteId;

  @override
  State<SiteDetailPage> createState() => _SiteDetailPageState();
}

class _SiteDetailPageState extends State<SiteDetailPage> {
  Future<OwnerSite>? _siteFuture;
  late String _siteName;
  bool _choosingDevice = false;
  String _selectedDevice = 'router';
  bool _siteReady = false;
  int _siteLoadVersion = 0;

  @override
  void initState() {
    super.initState();
    _siteName = widget.siteName;
    _reloadSite();
  }

  void _reloadSite() {
    _siteReady = false;
    final version = ++_siteLoadVersion;
    final siteId = widget.siteId;
    _siteFuture = siteId == null
        ? null
        : context.read<SiteRepository>().fetchSite(siteId).then((site) {
            if (mounted &&
                version == _siteLoadVersion &&
                site.name.isNotEmpty &&
                site.name != _siteName) {
              setState(() => _siteName = site.name);
            }
            return site;
          });
    _siteFuture?.then((_) {
      if (mounted && version == _siteLoadVersion) {
        setState(() => _siteReady = true);
      }
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_choosingDevice,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _choosingDevice) {
          setState(() => _choosingDevice = false);
        }
      },
      child: Scaffold(
        appBar: OwnerAppBar(
          title: _choosingDevice ? strings.text('addDevice') : _siteName,
          showDivider: true,
          leading: _choosingDevice
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => setState(() => _choosingDevice = false),
                )
              : null,
        ),
        bottomNavigationBar: OwnerBottomNavigation(
          selectedIndex: 1,
          hasAccess: context.watch<AppController>().hasSubscriptionAccess,
          onDestinationSelected: (index) {
            final app = context.read<AppController>();
            if (_choosingDevice) {
              setState(() => _choosingDevice = false);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                Navigator.of(context).pop();
                app.requestTab(index);
              });
            } else {
              Navigator.of(context).pop();
              app.requestTab(index);
            }
          },
        ),
        body: _choosingDevice
            ? _deviceChooser(strings, theme)
            : _siteBody(strings, theme),
      ),
    );
  }

  Widget _siteBody(AppStrings strings, ThemeData theme) {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              children: [
                FutureBuilder<OwnerSite>(
                  future: _siteFuture,
                  builder: (context, snapshot) {
                    if (widget.siteId == null) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(strings.text('siteDetailsNeedId')),
                        ),
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    if (snapshot.hasError || snapshot.data == null) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.text(
                                  snapshot.error is OwnerRepositoryException
                                      ? (snapshot.error!
                                                as OwnerRepositoryException)
                                            .messageKey
                                      : 'siteDetailsLoadFailed',
                                ),
                              ),
                              TextButton(
                                onPressed: () => setState(_reloadSite),
                                child: Text(strings.text('retry')),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final site = snapshot.data!;
                    final fixtureMode =
                        context.read<AuthRepository>()
                            is FixtureOwnerRepository &&
                        site.siteId.startsWith('fixture-');
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.text('siteEquipmentSummary', {
                            'routers': site.routerCount == null
                                ? strings.text('siteRouterCountUnavailable')
                                : strings.text(
                                    site.routerCount == 1
                                        ? 'routerCountSingular'
                                        : 'routerCountPlural',
                                    {'count': '${site.routerCount}'},
                                  ),
                            'accessPoints': strings.text(
                              site.accessPointCount == null
                                  ? 'siteApCountUnavailable'
                                  : site.accessPointCount == 1
                                  ? 'accessPointCountSingular'
                                  : 'accessPointCountPlural',
                              {'count': '${site.accessPointCount}'},
                            ),
                          }),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 14),
                        if (fixtureMode) ...[
                          Card(
                            child: Column(
                              children: [
                                _DeviceTile(
                                  title: strings.text('routerOne'),
                                  subtitle: strings.text('routerLastSeen'),
                                  onTap: () => _openFixtureRouter(
                                    context,
                                    site,
                                    strings.text('routerOne'),
                                  ),
                                ),
                                const Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                ),
                                _DeviceTile(
                                  title: strings.text('routerThree'),
                                  subtitle: strings.text('routerTwoLastSeen'),
                                  onTap: () => _openFixtureRouter(
                                    context,
                                    site,
                                    strings.text('routerThree'),
                                  ),
                                ),
                                const Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                ),
                                _DeviceTile(
                                  title: strings.text('lobbyAccessPoint'),
                                  subtitle: strings.text('apOnlineLastSeen'),
                                  onTap: () => Navigator.of(context).push<bool>(
                                    MaterialPageRoute<bool>(
                                      builder: (_) => AccessPointDetailPage(
                                        siteName: site.name,
                                        siteId: site.siteId,
                                        accessPoint: OwnerAccessPoint(
                                          apId: 'fixture-ap-lobby',
                                          name: strings.text(
                                            'lobbyAccessPoint',
                                          ),
                                          compatibility: 'SUPPORTED',
                                          status: 'ONLINE',
                                          lastSeenAt: DateTime.now(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (!fixtureMode &&
                            site.routers?.isNotEmpty == true) ...[
                          Card(
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < site.routers!.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    const Divider(
                                      height: 1,
                                      indent: 16,
                                      endIndent: 16,
                                    ),
                                  _DeviceTile(
                                    key: ValueKey(site.routers![i].routerId),
                                    title: site.routers![i].displayName,
                                    subtitle: _routerSubtitle(
                                      site.routers![i],
                                      strings,
                                    ),
                                    onTap: () => _openRouter(
                                      context,
                                      site,
                                      site.routers![i],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (!fixtureMode &&
                            site.accessPoints?.isNotEmpty == true) ...[
                          const SizedBox(height: 12),
                          Card(
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < site.accessPoints!.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    const Divider(
                                      height: 1,
                                      indent: 16,
                                      endIndent: 16,
                                    ),
                                  _DeviceTile(
                                    key: ValueKey(site.accessPoints![i].apId),
                                    title: site.accessPoints![i].name,
                                    subtitle: strings.text(
                                      site.accessPoints![i].status == 'ONLINE'
                                          ? 'reportingNormally'
                                          : site
                                                    .accessPoints![i]
                                                    .compatibility ==
                                                'UNSUPPORTED'
                                          ? 'telemetryUnsupported'
                                          : 'apStatusUnknown',
                                    ),
                                    onTap: () => Navigator.of(context)
                                        .push<bool>(
                                          MaterialPageRoute<bool>(
                                            builder: (_) =>
                                                AccessPointDetailPage(
                                                  siteName: site.name,
                                                  siteId: site.siteId,
                                                  accessPoint:
                                                      site.accessPoints![i],
                                                ),
                                          ),
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (!fixtureMode && site.routers == null) ...[
                          Text(
                            strings.text('routerInventoryUnavailable'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                        if (!fixtureMode && site.routers?.isEmpty == true)
                          Text(
                            strings.text('siteNoRouters'),
                            style: theme.textTheme.bodySmall,
                          ),
                        if (!fixtureMode && site.accessPointCount == null) ...[
                          const SizedBox(height: 12),
                          Text(
                            strings.text('siteApInventoryUnavailable'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 9),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.colorScheme.outline)),
            ),
            child: Column(
              children: [
                PrimaryButton(
                  label: strings.text('addRouterOrAp'),
                  cornerRadius: 12,
                  onPressed: _siteReady
                      ? () => setState(() => _choosingDevice = true)
                      : null,
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: !_siteReady
                      ? null
                      : () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => AccessPointUptimePage(
                              siteName: _siteName,
                              siteId: widget.siteId,
                            ),
                          ),
                        ),
                  child: Text(strings.text('viewSiteUptime')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openRouter(BuildContext context, OwnerSite site, OwnerRouter router) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RouterDetailPage(
          router: RouterSummary(
            name: router.displayName,
            site: site.name,
            minutesSinceReport: 0,
            routerId: router.routerId,
            siteId: site.siteId,
          ),
        ),
      ),
    );
  }

  void _openFixtureRouter(BuildContext context, OwnerSite site, String name) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RouterDetailPage(
          router: RouterSummary(
            name: name,
            site: site.name,
            minutesSinceReport: 1,
            routerId:
                'fixture-router-${name.toLowerCase().replaceAll(' ', '-')}',
            siteId: site.siteId,
          ),
        ),
      ),
    );
  }

  String _routerSubtitle(OwnerRouter router, AppStrings strings) {
    final reachability = switch (router.status) {
      'REACHABLE' => strings.text('sitePrivateReachable'),
      'UNREACHABLE' => strings.text('sitePrivateUnreachable'),
      _ => strings.text('sitePrivateUnverified'),
    };
    final guest = switch (router.guestReadiness) {
      'READY' => strings.text('siteGuestReady'),
      'FAILED' => strings.text('siteGuestFailed'),
      _ => strings.text('siteGuestUnverified'),
    };
    final seenAt = router.lastSeenAt;
    if (seenAt == null) {
      return '$reachability · $guest · ${strings.text('notReported')}';
    }
    final minutes = DateTime.now()
        .difference(seenAt)
        .inMinutes
        .clamp(0, 999999);
    final lastReport = minutes < 2
        ? strings.text('lastReportedOne')
        : minutes < 60
        ? strings.text('lastReportedPlural', {'count': minutes})
        : minutes < 1440
        ? strings.text('siteLastReportedHours', {'count': minutes ~/ 60})
        : strings.text('siteLastReportedDays', {'count': minutes ~/ 1440});
    return '$reachability · $guest · $lastReport';
  }

  Widget _deviceChooser(AppStrings strings, ThemeData theme) {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              children: [
                Text(
                  strings.text('siteDeviceTypeHint', {'site': _siteName}),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                Card(
                  child: Column(
                    children: [
                      _DeviceTile(
                        title: strings.text('mikrotikRouter'),
                        subtitle: strings.text('registerVerifyGuestAccess'),
                        selected: _selectedDevice == 'router',
                        onTap: () => setState(() => _selectedDevice = 'router'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      _DeviceTile(
                        title: strings.text('accessPoint'),
                        subtitle: strings.text('monitoringDeviceHint'),
                        selected: _selectedDevice == 'ap',
                        onTap: () => setState(() => _selectedDevice = 'ap'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 9),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.colorScheme.outline)),
            ),
            child: Column(
              children: [
                PrimaryButton(
                  label: strings.text('continue'),
                  cornerRadius: 12,
                  onPressed: _continueDevice,
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => setState(() => _choosingDevice = false),
                  child: Text(strings.text('cancel')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _continueDevice() async {
    if (_selectedDevice == 'router') {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              ConnectRouterPage(siteName: _siteName, siteId: widget.siteId),
        ),
      );
    } else {
      final returnToLocation = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) =>
              AccessPointSetupPage(siteName: _siteName, siteId: widget.siteId),
        ),
      );
      if (mounted) {
        setState(() {
          _choosingDevice = returnToLocation == true ? false : true;
          _reloadSite();
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _choosingDevice = false;
        _reloadSite();
      });
    }
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    super.key,
    required this.title,
    required this.subtitle,
    this.selected = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    dense: true,
    minVerticalPadding: 8,
    title: Text(
      title,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
    subtitle: Text(
      subtitle,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
    ),
    selected: selected,
    trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
