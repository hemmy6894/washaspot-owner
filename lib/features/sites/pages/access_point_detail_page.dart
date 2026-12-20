import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import 'uptime_event_history_page.dart';

class AccessPointDetailPage extends StatelessWidget {
  const AccessPointDetailPage({super.key, required this.siteName});

  final String siteName;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: strings.text('lobbyAccessPoint')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        children: [
          Text(
            '$siteName · ${strings.text('updatedTwoMinutes')}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          NoticeCard(
            title: strings.text('reportingNormally'),
            message: strings.text('lastSeenToday'),
            color: context.ownerColors.success,
            surface: context.ownerColors.successSurface,
            icon: Icons.check_circle_outline_rounded,
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.show_chart_rounded),
              title: Text(strings.text('sevenDayView')),
              subtitle: Text(strings.text('uptimeCoverageSample')),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            strings.text('accessPointMonitoringNotice'),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => UptimeEventHistoryPage(siteName: siteName),
              ),
            ),
            icon: const Icon(Icons.history_rounded),
            label: Text(strings.text('viewEventHistory')),
          ),
        ],
      ),
    );
  }
}
