import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_controller.dart';
import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import 'access_point_detail_page.dart';
import 'uptime_event_history_page.dart';

class AccessPointUptimePage extends StatefulWidget {
  const AccessPointUptimePage({super.key, required this.siteName, this.siteId});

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
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final range = strings.text(_days == 7 ? 'lastSevenDays' : 'lastThirtyDays');
    return Scaffold(
      appBar: OwnerAppBar(
        title: strings.text('accessPointsAndUptime'),
        showDivider: true,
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
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                children: [
                  Text(
                    '${widget.siteName} · $range',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _FilterPill(label: widget.siteName, selected: true),
                      const SizedBox(width: 8),
                      _FilterPill(label: range, onTap: _chooseRange),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FutureBuilder<_UptimeViewData>(
                    future: _data,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(22),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      if (snapshot.data?.error != null) {
                        final error = snapshot.data!.error;
                        final key = error is OwnerRepositoryException
                            ? error.messageKey
                            : 'apiRequestFailed';
                        final unavailable = key == 'telemetryUnavailable';
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NoticeCard(
                              title: strings.text(
                                unavailable ? 'telemetryUnavailable' : key,
                              ),
                              message: strings.text(
                                unavailable
                                    ? 'telemetryUnavailableDetail'
                                    : 'apUptimeLoadFailed',
                              ),
                              color: unavailable
                                  ? context.ownerColors.warning
                                  : theme.colorScheme.error,
                              surface: unavailable
                                  ? context.ownerColors.warningSurface
                                  : context.ownerColors.dangerSurface,
                              icon: Icons.wifi_tethering_error_rounded,
                              showAccentBar: true,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => setState(_reload),
                              child: Text(strings.text('retry')),
                            ),
                          ],
                        );
                      }
                      final data = snapshot.data!;
                      if (data.accessPoints.isEmpty) {
                        return Column(
                          children: [
                            NoticeCard(
                              title: strings.text('noAccessPoints'),
                              message: strings.text('noAccessPointsHint'),
                              color: context.ownerColors.warning,
                              surface: context.ownerColors.warningSurface,
                              icon: Icons.router_outlined,
                            ),
                          ],
                        );
                      }
                      final measurements = data.report['data'];
                      final count = measurements is List
                          ? measurements.length
                          : 0;
                      return Column(
                        children: [
                          Card(
                            child: Column(
                              children: [
                                for (
                                  var index = 0;
                                  index < data.accessPoints.length;
                                  index++
                                ) ...[
                                  if (index > 0)
                                    const Divider(
                                      height: 1,
                                      indent: 16,
                                      endIndent: 16,
                                    ),
                                  _AccessPointRow(
                                    point: data.accessPoints[index],
                                    onTap: () => Navigator.of(context)
                                        .push<bool>(
                                          MaterialPageRoute<bool>(
                                            builder: (_) =>
                                                AccessPointDetailPage(
                                                  siteName: widget.siteName,
                                                  siteId: widget.siteId,
                                                  accessPoint:
                                                      data.accessPoints[index],
                                                ),
                                          ),
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (data.telemetryError != null)
                            NoticeCard(
                              title: strings.text('telemetryUnavailable'),
                              message: strings.text('monitoringWaitTelemetry'),
                              color: context.ownerColors.warning,
                              surface: context.ownerColors.warningSurface,
                              showAccentBar: true,
                            )
                          else
                            Card(
                              child: ListTile(
                                title: Text(strings.text('uptimeMeasurements')),
                                subtitle: Text(
                                  strings.text('measurementCount', {
                                    'count': count,
                                  }),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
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
                    label: strings.text('viewEventHistory'),
                    onPressed: widget.siteId == null ? null : _openHistory,
                    cornerRadius: 12,
                  ),
                  TextButton(
                    onPressed: _chooseRange,
                    child: Text(strings.text('changeDateRange')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, this.selected = false, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.surfaceContainerHighest
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: selected
              ? null
              : Border.all(color: theme.colorScheme.outline),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected
                ? context.ownerColors.accent
                : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _AccessPointRow extends StatelessWidget {
  const _AccessPointRow({required this.point, required this.onTap});

  final OwnerAccessPoint point;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final lastSeen = point.lastSeenAt;
    final minutes = lastSeen == null
        ? null
        : DateTime.now().difference(lastSeen).inMinutes.clamp(0, 9999);
    final status = point.compatibility == 'UNSUPPORTED'
        ? strings.text('telemetryUnsupported')
        : '${strings.text(switch (point.status) {
            'ONLINE' => 'online',
            'OFFLINE' => 'apOffline',
            _ => 'apStatusUnknown',
          })} · ${minutes == null ? strings.text('notReported') : strings.text('lastSeen', {'count': minutes})}';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    point.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(status, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}
