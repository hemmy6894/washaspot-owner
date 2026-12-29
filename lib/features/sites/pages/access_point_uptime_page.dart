import '../location_layout.dart';
import '../../routers/pages/router_detail_page.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import 'access_point_detail_page.dart';
import 'uptime_event_history_page.dart';

class AccessPointUptimePage extends StatefulWidget {
  const AccessPointUptimePage({
    super.key,
    required this.siteName,
    this.siteId,
    this.site,
  });
  final OwnerSite? site;

  final String siteName;
  final String? siteId;

  @override
  State<AccessPointUptimePage> createState() => _AccessPointUptimePageState();
}

class _AccessPointUptimePageState extends State<AccessPointUptimePage> {
  int _days = 7;
  late Future<_UptimeViewData> _data;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final siteId = widget.siteId;
    if (siteId == null) {
      _data = Future.value(
        const _UptimeViewData(
          accessPoints: [],
          report: {},
          error: OwnerRepositoryException('siteDetailsNeedId'),
        ),
      );
      return;
    }
    final now = DateTime.now();
    final repository = context.read<SiteRepository>();
    _data = Future<_UptimeViewData>.delayed(Duration.zero, () async {
      try {
        final accessPoints = await repository.fetchSiteAccessPoints(siteId);
        try {
          final report = await repository.fetchSiteUptime(
            siteId: siteId,
            from: now.subtract(Duration(days: _days)),
            to: now,
          );
          return _UptimeViewData(accessPoints: accessPoints, report: report);
        } catch (error) {
          return _UptimeViewData(
            accessPoints: accessPoints,
            report: const {},
            telemetryError: error,
          );
        }
      } catch (error) {
        return _UptimeViewData(
          accessPoints: const [],
          report: const {},
          error: error,
        );
      }
    });
  }

  Future<void> _chooseRange() async {
    final strings = AppStrings.read(context);
    final days = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(strings.text('lastSevenDays')),
              onTap: () => Navigator.of(context).pop(7),
            ),
            ListTile(
              title: Text(strings.text('lastThirtyDays')),
              onTap: () => Navigator.of(context).pop(30),
            ),
          ],
        ),
      ),
    );
    if (!mounted || days == null || days == _days) return;
    setState(() {
      _days = days;
      _reload();
    });
  }

  void _openHistory() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => UptimeEventHistoryPage(
          siteName: widget.siteName,
          siteId: widget.siteId,
          days: _days,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context),
        t = AppStrings.of(context).text,
        site = widget.site;
    return FutureBuilder<_UptimeViewData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final points = data?.accessPoints ?? const <OwnerAccessPoint>[];
        final routers = site?.routers ?? const <OwnerRouter>[];
        return u.page(
          u.l('Devices and uptime', 'Muda wa huduma'),
          [
            u.txt(
              _days == 7
                  ? widget.siteName
                  : '${widget.siteName} · ${t("lastThirtyDays")}',
              15,
              u.muted,
              bold,
            ),
            u.gap(18),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else if (data == null || data.error != null)
              u.error(
                data?.error ?? snapshot.error,
                retryAction: () => setState(_reload),
              )
            else ...[
              u.scores(
                '${site?.routerCount ?? "—"}',
                '${points.length}',
                '${site?.activeSessionCount ?? "—"}',
              ),
              u.gap(25),
              u.h(u.aps),
              u.gap(12),
              if (points.isEmpty)
                u.txt(t('noAccessPoints'))
              else
                u.group([
                  for (final ap in points)
                    u.apItem(
                      ap,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AccessPointDetailPage(
                            siteName: widget.siteName,
                            siteId: widget.siteId,
                            accessPoint: ap,
                          ),
                        ),
                      ),
                      showAge: true,
                    ),
                ]),
              if (routers.isNotEmpty) ...[
                u.gap(25),
                u.h(u.l('Router', 'Ruta')),
                u.gap(12),
                u.group([
                  for (final router in routers)
                    u.routerItem(
                      router,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RouterDetailPage(
                            router: RouterSummary(
                              name: router.displayName,
                              site: widget.siteName,
                              minutesSinceReport: 0,
                              siteId: widget.siteId,
                              routerId: router.routerId,
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
              ],
              u.gap(16),
              if (data.telemetryError != null)
                u.error(
                  data.telemetryError,
                  retryAction: () => setState(_reload),
                )
              else if (data.report['data'] is List &&
                  (data.report['data'] as List).isEmpty)
                u.txt(t('measurementCount', {'count': '0'})),
            ],
          ],
          actions: [
            u.primary(
              u.l('Event history', 'Historia ya matukio'),
              ic: Icons.history,
              onPressed: _openHistory,
            ),
            u.secondary(t('changeDateRange'), onPressed: _chooseRange),
          ],
        );
      },
    );
  }
}

class _UptimeViewData {
  const _UptimeViewData({
    required this.accessPoints,
    required this.report,
    this.error,
    this.telemetryError,
  });

  final List<OwnerAccessPoint> accessPoints;
  final Map<String, Object?> report;
  final Object? error;
  final Object? telemetryError;
}
