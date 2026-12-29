import 'package:material_ui/material_ui.dart';

import '../settings_layout.dart';

import 'customer_payments_page.dart';

class IntegrationScopesPage extends StatelessWidget {
  const IntegrationScopesPage({super.key, required this.integration});
  final RecordData integration;
  @override
  Widget build(BuildContext context) {
    final u = SettingsLayout(context);
    final name = integration['name'] as String;
    final scopes = settingStrings(integration['scopes']);
    return u.page(
      name,
      [
        u.summary(
          Icons.account_balance_wallet_outlined,
          name,
          name == 'PalmPesa' ? u.customer : u.links,
          state: u.status(
            (integration['guest_status'] ?? integration['status']) as String?,
          ),
          level: integration['status'] == 'ACTIVE' ? 0 : 1,
        ),
        u.gap(22),
        u.h(u.l('Assigned access', 'Ruhusa alizopewa')),
        u.gap(11),
        if (scopes.isEmpty)
          u.note(Icons.shield_outlined, u.empty)
        else
          u.group([
            for (final code in scopes)
              switch (code) {
                'guest.payments.request' => u.item(
                  Icons.payments_outlined,
                  u.l('Payment requests', 'Maombi ya malipo'),
                  u.customer,
                  arrow: false,
                ),
                'guest.payments.status' => u.item(
                  Icons.receipt_long_outlined,
                  u.l('Payment status', 'Hali ya malipo'),
                  u.l('Read only', 'Kusoma tu'),
                  arrow: false,
                ),
                _ => u.item(Icons.shield_outlined, code, u.links, arrow: false),
              },
          ]),
        if (name != 'PalmPesa') ...[
          u.gap(19),
          u.note(
            Icons.lock_outline_rounded,
            u.l(
              'Credential value is not displayed.',
              'Taarifa za siri hazionyeshwi.',
            ),
          ),
        ],
      ],
      actions: [
        if (name == 'PalmPesa')
          u.secondary(
            u.customer,
            onPressed: () async {
              await u.open(const CustomerPaymentsPage());
              if (context.mounted) Navigator.pop(context);
            },
          ),
      ],
    );
  }
}
