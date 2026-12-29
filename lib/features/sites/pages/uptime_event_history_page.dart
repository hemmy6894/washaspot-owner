import '../location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';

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
    final u = LocationLayout(context), t = AppStrings.of(context).text;
    return FutureBuilder<_HistoryResult>(
      future: _history,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final groups = <String, List<_UptimePoint>>{};
        for (final point in data?.points ?? const <_UptimePoint>[]) {
          (groups[u.day(point.time)] ??= []).add(point);
        }
        return u.page(
          u.l('Event history', 'Historia ya matukio'),
          [
            u.txt(
              '${widget.siteName} · ${t(_days == 7 ? "lastSevenDays" : "lastThirtyDays")}',
              15,
              u.muted,
              bold,
            ),
            u.gap(24),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: CircularProgressIndicator())
            else if (data == null || data.error != null)
              u.error(
                (data?.error is OwnerRepositoryException &&
                        (data?.error as OwnerRepositoryException).messageKey ==
                            'apiRequestFailed')
                    ? const OwnerRepositoryException('uptimeHistoryLoadFailed')
                    : data?.error ?? snapshot.error,
                retryAction: () => setState(_load),
              )
            else if (data.points.isEmpty)
              u.info(
                Icons.schedule,
                t('noUptimeMeasurements'),
                t('noUptimeMeasurementsHint'),
              )
            else
              for (final group in groups.entries) ...[
                u.h(group.key),
                u.gap(12),
                u.group([
                  for (final point in group.value)
                    u.item(
                      point.status == 'ONLINE'
                          ? Icons.wifi_rounded
                          : Icons.wifi_off_rounded,
                      t(_statusKey(point.status)),
                      u.clock(point.time),
                      arrow: false,
                      level: point.status == 'ONLINE' ? 0 : 1,
                      onTap: () => _showPoint(point),
                    ),
                ]),
                u.gap(24),
              ],
          ],
          actions: [
            u.secondary(t('changeDateRange'), onPressed: _chooseRange),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: u.accent),
              onPressed: () => Navigator.maybePop(context),
              child: Text(t(widget.backLabelKey)),
            ),
          ],
        );
      },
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
