import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'uptime_event_history_page.dart';

class AccessPointUptimePage extends StatefulWidget {
  const AccessPointUptimePage({super.key, required this.siteName});

  final String siteName;

  @override
  State<AccessPointUptimePage> createState() => _AccessPointUptimePageState();
}

class _AccessPointUptimePageState extends State<AccessPointUptimePage> {
  String _range = '7';
  String _deviceFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('accessPointsAndUptime')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(
            '${widget.siteName} · ${strings.text(_range == '7' ? 'lastSevenDays' : 'lastThirtyDays')}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _deviceFilter,
            isExpanded: true,
            decoration: InputDecoration(labelText: strings.text('allDevices')),
            items: [
              DropdownMenuItem(
                value: 'all',
                child: Text(strings.text('allDevices')),
              ),
              DropdownMenuItem(
                value: 'compatible',
                child: Text(strings.text('compatibleDevices')),
              ),
              DropdownMenuItem(
                value: 'unsupported',
                child: Text(strings.text('unsupportedDevices')),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _deviceFilter = value);
              }
            },
          ),
          const SizedBox(height: 14),
          if (_deviceFilter != 'unsupported')
            _DeviceCard(
              title: strings.text('lobbyAccessPoint'),
              subtitle: strings.text('apOnlineLastSeen'),
              isSupported: true,
            ),
          if (_deviceFilter != 'compatible') const SizedBox(height: 10),
          if (_deviceFilter != 'compatible')
            _DeviceCard(
              title: strings.text('officeAccessPoint'),
              subtitle: strings.text('telemetryUnsupported'),
              isSupported: false,
            ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.text('observedUptime'),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    strings.text('uptimePercent'),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    strings.text('probeCoverage'),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: 0.986,
                    minHeight: 7,
                    color: theme.colorScheme.primary,
                    backgroundColor: context.ownerColors.chartTrack,
                  ),
                  const SizedBox(height: 5),
                  Text('98.6%', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    UptimeEventHistoryPage(siteName: widget.siteName),
              ),
            ),
            icon: const Icon(Icons.history_rounded),
            label: Text(strings.text('viewEventHistory')),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _range,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: strings.text('changeDateRange'),
            ),
            items: [
              DropdownMenuItem(
                value: '7',
                child: Text(strings.text('lastSevenDays')),
              ),
              DropdownMenuItem(
                value: '30',
                child: Text(strings.text('lastThirtyDays')),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _range = value);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.title,
    required this.subtitle,
    required this.isSupported,
  });

  final String title;
  final String subtitle;
  final bool isSupported;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(
        isSupported
            ? Icons.wifi_tethering_rounded
            : Icons.wifi_tethering_error_rounded,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: isSupported ? const Icon(Icons.chevron_right_rounded) : null,
    ),
  );
}
