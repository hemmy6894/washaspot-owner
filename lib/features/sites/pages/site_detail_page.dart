import 'package:material_ui/material_ui.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../routers/pages/router_detail_page.dart';
import 'access_point_detail_page.dart';
import 'access_point_setup_page.dart';
import 'access_point_uptime_page.dart';
import 'connect_router_page.dart';

class SiteDetailPage extends StatelessWidget {
  const SiteDetailPage({super.key, required this.siteName});

  final String siteName;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: OwnerAppBar(title: siteName),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                children: [
                  Text(
                    strings.text('siteEquipmentSummary'),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Column(
                      children: [
                        _DeviceTile(
                          title: strings.text('routerOne'),
                          subtitle: strings.text('routerLastSeen'),
                          icon: Icons.router_outlined,
                          onTap: () => _openRouter(
                            context,
                            strings.text('routerOne'),
                            minutesSinceReport: 1,
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        _DeviceTile(
                          title: strings.text('routerThree'),
                          subtitle: strings.text('routerTwoLastSeen'),
                          icon: Icons.router_outlined,
                          onTap: () => _openRouter(
                            context,
                            strings.text('routerThree'),
                            minutesSinceReport: 1,
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        _DeviceTile(
                          title: strings.text('lobbyAccessPoint'),
                          subtitle: strings.text('apOnlineLastSeen'),
                          icon: Icons.wifi_tethering_rounded,
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AccessPointDetailPage(siteName: siteName),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 9),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: Column(
                children: [
                  PrimaryButton(
                    label: strings.text('addRouterOrAp'),
                    icon: Icons.add_rounded,
                    onPressed: () => _showDeviceChooser(context, strings),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AccessPointUptimePage(siteName: siteName),
                      ),
                    ),
                    child: Text(strings.text('viewSiteUptime')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openRouter(
    BuildContext context,
    String name, {
    required int minutesSinceReport,
  }) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RouterDetailPage(
          router: RouterSummary(
            name: name,
            site: siteName,
            minutesSinceReport: minutesSinceReport,
          ),
        ),
      ),
    );
  }

  Future<void> _showDeviceChooser(
    BuildContext context,
    AppStrings strings,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.text('chooseDeviceType'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.router_outlined),
                title: Text(strings.text('mikrotikRouter')),
                subtitle: Text(strings.text('registerVerifyGuestAccess')),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => ConnectRouterPage(siteName: siteName),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.wifi_tethering_rounded),
                title: Text(strings.text('accessPoint')),
                subtitle: Text(strings.text('monitoringDeviceHint')),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => AccessPointSetupPage(siteName: siteName),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 1),
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
