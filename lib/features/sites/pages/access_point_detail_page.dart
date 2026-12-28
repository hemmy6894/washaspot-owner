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
import 'uptime_event_history_page.dart';

class AccessPointDetailPage extends StatefulWidget {
  const AccessPointDetailPage({
    super.key,
    required this.siteName,
    this.siteId,
    this.accessPoint,
  });

  final String siteName;
  final String? siteId;
  final OwnerAccessPoint? accessPoint;

  @override
  State<AccessPointDetailPage> createState() => _AccessPointDetailPageState();
}

class _AccessPointDetailPageState extends State<AccessPointDetailPage> {
  late Future<OwnerAccessPoint?> _accessPoint;

  @override
  void initState() {
    super.initState();
    _loadAccessPoint();
  }

  void _loadAccessPoint() {
    final siteId = widget.siteId;
    final apId = widget.accessPoint?.apId;
    _accessPoint = siteId == null || apId == null || apId.startsWith('fixture-')
        ? Future.value(widget.accessPoint)
        : context.read<SiteRepository>().fetchAccessPoint(
            siteId: siteId,
            apId: apId,
          );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: widget.accessPoint?.name ?? strings.text('accessPointDetails'),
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
                  FutureBuilder<OwnerAccessPoint?>(
                    future: _accessPoint,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.siteName),
                            const SizedBox(height: 16),
                            const Center(child: CircularProgressIndicator()),
                          ],
                        );
                      }
                      final accessPoint = snapshot.data;
                      if (snapshot.hasError || accessPoint == null) {
                        final error = snapshot.error;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.siteName),
                            const SizedBox(height: 16),
                            NoticeCard(
                              title: strings.text('apDetailsLoadFailed'),
                              message: strings.text(
                                error is OwnerRepositoryException
                                    ? error.messageKey
                                    : 'apiRequestFailed',
                              ),
                              color: Theme.of(context).colorScheme.error,
                              surface: context.ownerColors.dangerSurface,
                              showAccentBar: true,
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: context.ownerColors.accent,
                              ),
                              onPressed: () => setState(_loadAccessPoint),
                              child: Text(strings.text('retry')),
                            ),
                          ],
                        );
                      }
                      final lastSeenAt = accessPoint.lastSeenAt;
                      final isOnline =
                          accessPoint.status == 'ONLINE' && lastSeenAt != null;
                      final isUnsupported =
                          accessPoint.compatibility == 'UNSUPPORTED';
                      final statusKey = isUnsupported
                          ? 'telemetryUnsupported'
                          : isOnline
                          ? 'reportingNormally'
                          : 'apStatusUnknown';
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.siteName} · ${strings.text(statusKey)}',
                          ),
                          const SizedBox(height: 16),
                          NoticeCard(
                            title: accessPoint.compatibility == 'UNSUPPORTED'
                                ? strings.text('telemetryUnsupported')
                                : strings.text(
                                    isOnline
                                        ? 'reportingNormally'
                                        : 'apStatusUnknown',
                                  ),
                            message: isOnline
                                ? strings
                                      .text('lastSeenAtTime')
                                      .replaceAll(
                                        '{time}',
                                        MaterialLocalizations.of(context)
                                            .formatTimeOfDay(
                                              TimeOfDay.fromDateTime(
                                                lastSeenAt.toLocal(),
                                              ),
                                            ),
                                      )
                                : strings.text('accessPointMonitoringNotice'),
                            color: isOnline
                                ? context.ownerColors.success
                                : context.ownerColors.warning,
                            surface: isOnline
                                ? context.ownerColors.successSurface
                                : context.ownerColors.warningSurface,
                            showAccentBar: true,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: ListTile(
                      title: Text(strings.text('sevenDayView')),
                      subtitle: Text(strings.text('monitoringWaitTelemetry')),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
              ),
              child: Column(
                children: [
                  PrimaryButton(
                    label: strings.text('viewEventHistory'),
                    onPressed: widget.siteId == null
                        ? null
                        : () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => UptimeEventHistoryPage(
                                siteName: widget.siteName,
                                siteId: widget.siteId,
                                backLabelKey: 'backToAccessPoint',
                              ),
                            ),
                          ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: context.ownerColors.accent,
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(strings.text('backToSite')),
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
