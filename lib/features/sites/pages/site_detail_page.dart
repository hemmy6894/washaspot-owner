import '../location_layout.dart';
import 'add_location_page.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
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
  String? _guestWifiName;

  int _siteLoadVersion = 0;

  @override
  void initState() {
    super.initState();
    _siteName = widget.siteName;
    _reloadSite();
  }

  void _reloadSite() {
    final version = ++_siteLoadVersion;
    final siteId = widget.siteId;
    _siteFuture = siteId == null
        ? null
        : context.read<SiteRepository>().fetchSite(siteId).then((site) {
            if (mounted && version == _siteLoadVersion) {
              _guestWifiName = site.guestWifiName;
            }
            if (mounted &&
                version == _siteLoadVersion &&
                site.name.isNotEmpty &&
                site.name != _siteName) {
              setState(() => _siteName = site.name);
            }
            return site;
          });
  }

  Future<void> _reload() async {
    setState(_reloadSite);
    try {
      await _siteFuture;
    } catch (_) {
      /* Handled by the view. */
    }
  }

  Future<void> _show(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(_reloadSite);
  }

  void _choose(String type) {
    _continueDevice(type);
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context), t = AppStrings.of(context).text;
    if (_choosingDevice) {
      void back() => setState(() => _choosingDevice = false);
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) back();
        },
        child: u.page(u.l('Add device', 'Ongeza kifaa'), [
          u.txt(_siteName, 16, u.muted, bold),
          u.gap(18),
          u.tap(
            u.info(
              Icons.router_outlined,
              u.l('MikroTik router', 'Ruta ya MikroTik'),
              u.l(
                'Manages guest sign-in and passes.',
                'Inasimamia kuingia na vibali.',
              ),
              link: true,
            ),
            () => _choose('router'),
          ),
          u.gap(13),
          u.tap(
            u.info(
              Icons.wifi_rounded,
              u.l('Access point', 'Kifaa cha Wi-Fi'),
              u.l(
                'Shares Wi-Fi at this location.',
                'Husambaza Wi-Fi katika eneo hili.',
              ),
              link: true,
            ),
            () => _choose('ap'),
          ),
        ], onBack: back),
      );
    }
    return FutureBuilder<OwnerSite>(
      future: _siteFuture,
      builder: (context, snapshot) {
        final site = snapshot.data;
        if (site == null || snapshot.connectionState != ConnectionState.done) {
          return u.page(_siteName, [
            if (widget.siteId == null)
              u.txt(t('siteDetailsNeedId'))
            else if (snapshot.hasError)
              u.error(snapshot.error, retryAction: _reload)
            else
              const Center(child: CircularProgressIndicator()),
          ]);
        }
        final fixture =
            context.read<AuthRepository>() is FixtureOwnerRepository &&
            site.siteId.startsWith('fixture-');
        final routers =
            site.routers ??
            [
              if (fixture)
                for (final key in ['routerOne', 'routerThree'])
                  OwnerRouter(
                    routerId:
                        'fixture-router-${t(key).toLowerCase().replaceAll(" ", "-")}',
                    siteId: site.siteId,
                    displayName: t(key),
                    status: 'ONLINE',
                  ),
            ];
        final aps =
            site.accessPoints ??
            [
              if (fixture)
                OwnerAccessPoint(
                  apId: 'fixture-ap-lobby',
                  name: t('lobbyAccessPoint'),
                  compatibility: 'SUPPORTED',
                  status: 'ONLINE',
                ),
            ];
        return u.heroPage(
          _siteName,
          site.guestWifiName ?? site.timeZone,
          [
            u.scores(
              '${site.routerCount ?? site.routers?.length ?? "—"}',
              '${site.accessPointCount ?? site.accessPoints?.length ?? "—"}',
              '${site.activeSessionCount ?? "—"}',
            ),
            u.gap(21),
            u.h(u.l('Routers', 'Ruta')),
            u.gap(10),
            if (routers.isNotEmpty)
              u.group([
                for (final router in routers)
                  u.routerItem(
                    router,
                    () => _show(
                      RouterDetailPage(
                        router: RouterSummary(
                          name: router.displayName,
                          site: site.name,
                          minutesSinceReport: 0,
                          routerId: router.routerId,
                          siteId: site.siteId,
                        ),
                      ),
                    ),
                  ),
              ])
            else
              u.note(
                Icons.router_outlined,
                t(
                  site.routerCount == 0
                      ? 'siteNoRouters'
                      : 'routerInventoryUnavailable',
                ),
              ),
            u.gap(20),
            u.tap(
              u.h(u.aps, u.l('View uptime', 'Muda wa huduma')),
              () => _show(
                AccessPointUptimePage(
                  site: site,
                  siteName: site.name,
                  siteId: site.siteId,
                ),
              ),
            ),
            u.gap(10),
            if (aps.isNotEmpty)
              u.group([
                for (final ap in aps)
                  u.apItem(
                    ap,
                    () => _show(
                      AccessPointDetailPage(
                        siteName: site.name,
                        siteId: site.siteId,
                        accessPoint: ap,
                      ),
                    ),
                  ),
              ])
            else
              u.note(
                Icons.wifi_rounded,
                site.accessPointCount == 0
                    ? u.l('No access points yet', 'Bado hakuna vifaa')
                    : t('siteApInventoryUnavailable'),
              ),
            u.gap(18),
            u.primary(
              u.l('Add device', 'Ongeza kifaa'),
              ic: Icons.add_rounded,
              onPressed: () => setState(() => _choosingDevice = true),
            ),
          ],
          parent: u.sites,
          icon: Icons.edit_outlined,
          action: () => _show(AddLocationPage(site: site)),
          label: u.l('Edit location', 'Hariri eneo'),
          refresh: _reload,
        );
      },
    );
  }

  Future<void> _continueDevice(String type) async {
    if (type == 'router') {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ConnectRouterPage(
            siteName: _siteName,
            siteId: widget.siteId,
            guestWifiName: _guestWifiName,
          ),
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
