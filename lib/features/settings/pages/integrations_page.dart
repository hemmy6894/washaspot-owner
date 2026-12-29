import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../settings_layout.dart';

import 'integration_scopes_page.dart';
import 'customer_payments_page.dart';

class IntegrationsPage extends StatefulWidget {
  const IntegrationsPage({super.key});
  @override
  State<IntegrationsPage> createState() => _Integrations();
}

class _Integrations extends State<IntegrationsPage> {
  Future<List<RecordData>>? services;
  void refresh() => setState(() {
    services = null;
  });
  Future<void> show(SettingsLayout u, Widget page) async {
    await u.open(page);
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    return u.load(
      u.links,
      services ??= context.read<OwnerSettingsRepository>().fetchIntegrations(),
      refresh,
      (list) => u.page(
        u.links,
        [
          u.h(u.l('Connected services', 'Huduma zilizounganishwa')),
          u.gap(12),
          if (list.isEmpty)
            u.note(Icons.hub_outlined, u.empty)
          else
            u.group([
              for (final service in list)
                u.item(
                  Icons.account_balance_wallet_outlined,
                  service['name']?.toString() ?? u.unavailable,
                  service['name'] == 'PalmPesa'
                      ? u.l('Mobile money', 'Pesa kwa simu')
                      : u.l('Service access', 'Ruhusa za huduma'),
                  status: u.status(
                    (service['guest_status'] ?? service['status'])?.toString(),
                  ),
                  level: integrationReady(service) ? 0 : 1,
                  onTap: () =>
                      show(u, IntegrationScopesPage(integration: service)),
                ),
            ]),
          u.gap(19),
          u.note(
            Icons.shield_outlined,
            u.l(
              'Review what each service can access.',
              'Angalia ruhusa za kila huduma.',
            ),
          ),
        ],
        trailing: u.refreshButton(refresh),
        actions: [
          if (u.showNetworkTools)
            u.primary(
              u.customer,
              ic: Icons.payments_outlined,
              onPressed: () => show(u, const CustomerPaymentsPage()),
            ),
        ],
      ),
    );
  }
}
