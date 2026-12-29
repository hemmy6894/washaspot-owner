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
                  service['name'] as String,
                  service['name'] == 'PalmPesa'
                      ? u.customer
                      : u.l('Service access', 'Ruhusa za huduma'),
                  status: u.status(
                    (service['guest_status'] ?? service['status']) as String?,
                  ),
                  level: service['status'] == 'ACTIVE' ? 0 : 1,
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
        actions: [
          if (!list.any((s) => s['name'] == 'PalmPesa'))
            u.secondary(
              u.customer,
              onPressed: () => show(u, const CustomerPaymentsPage()),
            ),
        ],
      ),
    );
  }
}
