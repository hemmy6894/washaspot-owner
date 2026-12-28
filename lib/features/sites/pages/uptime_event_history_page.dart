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

class UptimeEventHistoryPage extends StatefulWidget {
  const UptimeEventHistoryPage({
    super.key,
    required this.siteName,
    this.siteId,
    this.days = 7,
    this.backLabelKey = 'backToUptime',
  });

  final String siteName;
  final String? siteId;
  final int days;
  final String backLabelKey;

  @override
  State<UptimeEventHistoryPage> createState() => _UptimeEventHistoryPageState();
}

class _UptimeEventHistoryPageState extends State<UptimeEventHistoryPage> {
  late int _days;
  late Future<_HistoryResult> _history;

  @override
  void initState() {
    super.initState();
    _days = widget.days == 30 ? 30 : 7;
    _load();
  }

  void _load() {
    final siteId = widget.siteId;
    if (siteId == null) {
      _history = Future.value(
        const _HistoryResult(
          points: [],
          error: OwnerRepositoryException('siteDetailsNeedId'),
        ),
      );
      return;
    }
    final now = DateTime.now();
    final repository = context.read<SiteRepository>();
    _history = Future<_HistoryResult>.delayed(Duration.zero, () async {
      try {
        final report = await repository.fetchSiteUptime(
          siteId: siteId,
          from: now.subtract(Duration(days: _days)),
          to: now,
        );
        final raw = report['data'];
        if (raw is! List) {
          return const _HistoryResult(
            points: [],
            error: OwnerRepositoryException('apiRequestFailed'),
          );
        }
        final points = <_UptimePoint>[];
        for (final item in raw) {
          if (item is! Map) {
            throw const OwnerRepositoryException('apiRequestFailed');
          }
          final time = DateTime.tryParse(item['timestamp']?.toString() ?? '');
          final status = item['status']?.toString();
          if (time == null ||
              !['ONLINE', 'OFFLINE', 'UNKNOWN'].contains(status)) {
            throw const OwnerRepositoryException('apiRequestFailed');
          }
          points.add(_UptimePoint(time, status!));
        }
        points.sort((a, b) => b.time.compareTo(a.time));
        return _HistoryResult(points: points);
      } catch (error) {
        return _HistoryResult(points: const [], error: error);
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
      _load();
    });
  }

  void _showPoint(_UptimePoint point) {
    final strings = AppStrings.read(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.text('uptimeMeasurementDetail'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              Text(strings.text(_statusKey(point.status))),
              const SizedBox(height: 6),
              Text(_utcLabel(point.time)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final range = strings.text(
      _days == 30 ? 'lastThirtyDays' : 'lastSevenDays',
    );
    return Scaffold(
      appBar: OwnerAppBar(
        title: strings.text('uptimeEventHistory'),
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
                  const SizedBox(height: 28),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HistoryPill(
                        label: strings.text('allDevices'),
                        selected: true,
                      ),
                      _HistoryPill(label: range, onTap: _chooseRange),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FutureBuilder<_HistoryResult>(
                    future: _history,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(22),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final result = snapshot.data!;
                      if (result.error != null) {
                        final error = result.error;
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
                                    ? 'uptimeHistoryUnavailableDetail'
                                    : 'uptimeHistoryLoadFailed',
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
                              style: TextButton.styleFrom(
                                foregroundColor: context.ownerColors.accent,
                              ),
                              onPressed: () => setState(_load),
                              child: Text(strings.text('retry')),
                            ),
                          ],
                        );
                      }
                      if (result.points.isEmpty) {
                        return NoticeCard(
                          title: strings.text('noUptimeMeasurements'),
                          message: strings.text('noUptimeMeasurementsHint'),
                          color: context.ownerColors.warning,
                          surface: context.ownerColors.warningSurface,
                          icon: Icons.history_rounded,
                        );
                      }
                      return Card(
                        child: Column(
                          children: [
                            for (var i = 0; i < result.points.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                ),
                              _PointRow(
                                point: result.points[i],
                                onTap: () => _showPoint(result.points[i]),
                              ),
                            ],
                          ],
                        ),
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
                    label: strings.text('changeDateRange'),
                    onPressed: _chooseRange,
                    cornerRadius: 12,
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: context.ownerColors.accent,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(strings.text(widget.backLabelKey)),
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

class _HistoryResult {
  const _HistoryResult({required this.points, this.error});
  final List<_UptimePoint> points;
  final Object? error;
}

class _UptimePoint {
  const _UptimePoint(this.time, this.status);
  final DateTime time;
  final String status;
}

String _statusKey(String status) => switch (status) {
  'ONLINE' => 'onlineMeasurement',
  'OFFLINE' => 'offlineMeasurement',
  _ => 'unknownMeasurement',
};

String _utcLabel(DateTime value) {
  final utc = value.toUtc().toIso8601String();
  return '${utc.substring(0, 16).replaceFirst('T', ' ')} UTC';
}

class _HistoryPill extends StatelessWidget {
  const _HistoryPill({required this.label, this.selected = false, this.onTap});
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

class _PointRow extends StatelessWidget {
  const _PointRow({required this.point, required this.onTap});
  final _UptimePoint point;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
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
                    strings.text(_statusKey(point.status)),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(_utcLabel(point.time), style: theme.textTheme.bodySmall),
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
