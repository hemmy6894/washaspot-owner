import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import 'access_point_detail_page.dart';

class AccessPointSetupPage extends StatefulWidget {
  const AccessPointSetupPage({super.key, required this.siteName});

  final String siteName;

  @override
  State<AccessPointSetupPage> createState() => _AccessPointSetupPageState();
}

class _AccessPointSetupPageState extends State<AccessPointSetupPage> {
  final _labelController = TextEditingController(text: 'Lobby access point');
  bool _saved = false;

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(
        title: _saved
            ? strings.text('accessPointAdded')
            : strings.text('addAccessPoint'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.siteName} · ${strings.text('monitoringSetup')}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              if (_saved)
                NoticeCard(
                  title: strings.text('monitoringNotAvailableYet'),
                  message: strings.text('monitoringWaitTelemetry'),
                  color: theme.colorScheme.primary,
                  surface: theme.colorScheme.surfaceContainerHighest,
                  icon: Icons.wifi_tethering_error_rounded,
                )
              else ...[
                Text(
                  strings.text('deviceLabel'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 7),
                TextField(controller: _labelController),
                const SizedBox(height: 18),
                Text(
                  strings.text('monitoringDevice'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline_rounded),
                    title: Text(strings.text('selectCompatibleDevice')),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  strings.text('onlySupportedDevicesReport'),
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const Spacer(),
              PrimaryButton(
                label: _saved
                    ? strings.text('checkMonitoringStatus')
                    : strings.text('saveAndCheckSupport'),
                onPressed: () {
                  if (_saved) {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AccessPointDetailPage(siteName: widget.siteName),
                      ),
                    );
                  } else {
                    setState(() => _saved = true);
                  }
                },
              ),
              const SizedBox(height: 7),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    strings.text(_saved ? 'backToLocation' : 'cancel'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
