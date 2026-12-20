import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/owner_app_bar.dart';

class UptimeEventHistoryPage extends StatelessWidget {
  const UptimeEventHistoryPage({super.key, required this.siteName});

  final String siteName;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('uptimeEventHistory')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(
            '$siteName · ${strings.text('lastSevenDays')}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.check_circle_outline_rounded),
              title: Text(strings.text('deviceReportingRestored')),
              subtitle: Text('${strings.text('lobbyAccessPoint')} · 10:12 EAT'),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(strings.text('noRecentMeasurements')),
              subtitle: Text('${strings.text('lobbyAccessPoint')} · 09:58 EAT'),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(strings.text('telemetryUnsupported')),
              subtitle: Text(strings.text('officeAccessPoint')),
            ),
          ),
        ],
      ),
    );
  }
}
